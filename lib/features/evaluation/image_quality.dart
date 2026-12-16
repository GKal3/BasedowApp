import 'dart:math' as math;

import 'package:opencv_dart/opencv_dart.dart' as cv;

import '../../models/eye_boxes.dart';

enum QualityIssue {
  unreadable,
  lowResolution,
  blurry,
  tooDark,
  tooBright,
  clippedDark,
  clippedBright,
  unevenLight,
}

class QualityReport {
  const QualityReport({required this.issues, required this.metrics});

  final List<QualityIssue> issues;
  final Map<String, double> metrics;

  bool get passed => issues.isEmpty;
}

abstract class ImageQualityAssessor {
  Future<QualityReport> assess(String photoPath, EyeBoxes boxes);
}

class OpenCvQualityAssessor implements ImageQualityAssessor {
  // ---- SOGLIE: valori iniziali, DA TARARE con le tue foto ----
  static const minEyeWidthPx = 120.0;
  static const minSharpness = 60.0; // varianza del Laplaciano
  static const minMean = 70.0, maxMean = 190.0;
  static const maxDarkFraction = 0.15; // pixel < 25
  static const maxBrightFraction = 0.03; // pixel > 250
  static const maxSideDiff = 0.25; // |sx - dx| / media

  static const _evalWidth = 200;

  /// Dati dell'ultima analisi (per il pannello di debug).
  static String lastDebug = '';

  @override
  Future<QualityReport> assess(String photoPath, EyeBoxes boxes) async {
    final img = cv.imread(photoPath);
    if (img.isEmpty) {
      lastDebug = 'Immagine non letta';
      return const QualityReport(
        issues: [QualityIssue.unreadable],
        metrics: {},
      );
    }
    final w = img.cols, h = img.rows;
    final issues = <QualityIssue>[];

    // ---- 1. Occhi: risoluzione e nitidezza ----
    final sharp = <double>[];
    var minEyeW = double.infinity;
    for (final b in [boxes.od, boxes.os]) {
      final x = (b.left * w).clamp(0, w - 2).toInt();
      final y = (b.top * h).clamp(0, h - 2).toInt();
      final bw = (b.width * w).clamp(2, w - x).toInt();
      final bh = (b.height * h).clamp(2, h - y).toInt();
      minEyeW = math.min(minEyeW, bw.toDouble());

      final gray = cv.cvtColor(
        img.region(cv.Rect(x, y, bw, bh)),
        cv.COLOR_BGR2GRAY,
      );
      final small = cv.resize(gray, (
        _evalWidth,
        math.max(2, (_evalWidth * bh / bw).round()),
      ));
      final lap = cv.laplacian(small, cv.MatType.CV_64F);
      final (_, std) = cv.meanStdDev(lap);
      sharp.add(std.val1 * std.val1); // varianza
    }
    final sharpness = sharp.reduce(math.min); // vale l'occhio peggiore

    // ---- 2. Volto: luminosità, clipping, uniformità ----
    final od = boxes.od, os = boxes.os;
    final odCx = (od.left + od.width / 2) * w;
    final odCy = (od.top + od.height / 2) * h;
    final osCx = (os.left + os.width / 2) * w;
    final osCy = (os.top + os.height / 2) * h;
    final iod = math.sqrt(math.pow(odCx - osCx, 2) + math.pow(odCy - osCy, 2));
    final midX = (odCx + osCx) / 2, midY = (odCy + osCy) / 2;

    final fx0 = (midX - 1.4 * iod).clamp(0, w - 2).toInt();
    final fx1 = (midX + 1.4 * iod).clamp(fx0 + 2, w).toInt();
    final fy0 = (midY - 1.2 * iod).clamp(0, h - 2).toInt();
    final fy1 = (midY + 1.4 * iod).clamp(fy0 + 2, h).toInt();

    final faceGray = cv.cvtColor(
      img.region(cv.Rect(fx0, fy0, fx1 - fx0, fy1 - fy0)),
      cv.COLOR_BGR2GRAY,
    );
    final face = cv.resize(faceGray, (
      240,
      math.max(2, (240 * (fy1 - fy0) / (fx1 - fx0)).round()),
    ));
    final fw = face.cols, fh = face.rows;
    final total = (fw * fh).toDouble();

    final mean = face.mean().val1; // se non compila: cv.mean(face).val1
    final darkFrac = cv.countNonZero(cv.inRangebyScalar(
          face, cv.Scalar(0, 0, 0, 0), cv.Scalar(25, 0, 0, 0))) /
        total;
    final brightFrac = cv.countNonZero(cv.inRangebyScalar(
          face, cv.Scalar(250, 0, 0, 0), cv.Scalar(255, 0, 0, 0))) /
        total;

    final left = face.region(cv.Rect(0, 0, fw ~/ 2, fh)).mean().val1;
    final right = face.region(cv.Rect(fw ~/ 2, 0, fw - fw ~/ 2, fh)).mean().val1;
    final sideDiff = (left - right).abs() / math.max(1.0, (left + right) / 2);

    // ---- 3. Verdetti ----
    if (minEyeW < minEyeWidthPx) issues.add(QualityIssue.lowResolution);
    if (sharpness < minSharpness) issues.add(QualityIssue.blurry);
    if (mean < minMean) issues.add(QualityIssue.tooDark);
    if (mean > maxMean) issues.add(QualityIssue.tooBright);
    if (darkFrac > maxDarkFraction) issues.add(QualityIssue.clippedDark);
    if (brightFrac > maxBrightFraction) issues.add(QualityIssue.clippedBright);
    if (sideDiff > maxSideDiff) issues.add(QualityIssue.unevenLight);

    final metrics = {
      'eyeWidthPx': minEyeW,
      'sharpness': sharpness,
      'mean': mean,
      'darkFrac': darkFrac,
      'brightFrac': brightFrac,
      'sideDiff': sideDiff,
    };
    lastDebug = 'larghezza occhio: ${minEyeW.toStringAsFixed(0)} px\n'
        'nitidezza: ${sharpness.toStringAsFixed(1)}\n'
        'luminosità media: ${mean.toStringAsFixed(0)}\n'
        'pixel scuri: ${(darkFrac * 100).toStringAsFixed(1)}%\n'
        'pixel bruciati: ${(brightFrac * 100).toStringAsFixed(1)}%\n'
        'differenza sx/dx: ${(sideDiff * 100).toStringAsFixed(0)}%\n'
        'problemi: ${issues.isEmpty ? "nessuno" : issues.map((i) => i.name).join(", ")}';

    return QualityReport(issues: issues, metrics: metrics);
  }
}