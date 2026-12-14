import 'dart:math' as math;
import 'dart:typed_data';
import 'package:opencv_dart/opencv_dart.dart' as cv;
import '../../models/calibration.dart';
import '../../models/eye_boxes.dart';

/// Motivo per cui il pallino non è utilizzabile.
enum MarkerFailure {
  unreadable,      // foto non leggibile o area di ricerca vuota
  notFound,        // nessun pallino verde
  ambiguous,       // più di un pallino verde
  cutOff,          // pallino toccato dal bordo dell'area di ricerca
  implausibleSize, // dimensione incoerente con la distanza tra gli occhi
}

/// Esito del rilevamento: o la calibrazione, o il motivo del fallimento.
class MarkerResult {
  const MarkerResult.ok(Calibration this.calibration) : failure = null;
  const MarkerResult.fail(MarkerFailure this.failure) : calibration = null;

  final Calibration? calibration;
  final MarkerFailure? failure;
}

/// Interfaccia per il rilevamento del pallino verde di calibrazione.
abstract class MarkerDetector {
  Future<MarkerResult> detect(String photoPath, EyeBoxes boxes);
}

class OpenCvMarkerDetector implements MarkerDetector {
  /// DIAMETRO REALE DEL PALLINO DA CONFERMARE
  static const markerDiameterMm = 14.0;

  // Verde in HSV OpenCV (H 0..179).
  static const _hLow = 40, _hHigh = 85;
  static const _sLow = 110, _vLow = 60;

  // Fascia accettata per raggio_pallino / distanza_occhi.
  static const _minRatio = 0.08, _maxRatio = 0.17;

  static const _minCircularity = 0.7;

  /// DEBUG
  static String lastDebug = '';
  static Uint8List? lastMask;

  @override
  Future<MarkerResult> detect(String photoPath, EyeBoxes boxes) async {
    lastMask = null;

    final img = cv.imread(photoPath);
    if (img.isEmpty) {
      lastDebug = 'Immagine non letta';   /// DEBUG
      return const MarkerResult.fail(MarkerFailure.unreadable);
    }
    final w = img.cols, h = img.rows;

    // 1. ROI: fascia sopra gli occhi, centrata tra i due.
    final od = boxes.od, os = boxes.os;
    final odCx = (od.left + od.width / 2) * w;
    final odCy = (od.top + od.height / 2) * h;
    final osCx = (os.left + os.width / 2) * w;
    final osCy = (os.top + os.height / 2) * h;
    final iod = math.sqrt(math.pow(odCx - osCx, 2) + math.pow(odCy - osCy, 2));
    final midX = (odCx + osCx) / 2, midY = (odCy + osCy) / 2;

    final x0 = (midX - iod).clamp(0, w - 1).toInt();
    final x1 = (midX + iod).clamp(1, w).toInt();
    final y0 = (midY - 2.2 * iod).clamp(0, h - 1).toInt();
    final y1 = (midY - 0.4 * iod).clamp(1, h).toInt();
    if (x1 - x0 < 10 || y1 - y0 < 10) {
      lastDebug = 'ROI troppo piccola';   /// DEBUG
      return const MarkerResult.fail(MarkerFailure.unreadable);
    }
    final roiW = x1 - x0, roiH = y1 - y0;

    final roi = img.region(cv.Rect(x0, y0, roiW, roiH));

    // 2. HSV + soglia sul verde.
    final hsv = cv.cvtColor(roi, cv.COLOR_BGR2HSV);
    final mask = cv.inRangebyScalar(
      hsv,
      cv.Scalar(_hLow.toDouble(), _sLow.toDouble(), _vLow.toDouble(), 0),
      cv.Scalar(_hHigh.toDouble(), 255, 255, 0),
    );
    final greenPx = cv.countNonZero(mask);  /// DEBUG

    // 3. Morfologia per togliere rumore.
    final k = cv.getStructuringElement(cv.MORPH_ELLIPSE, (5, 5));
    final clean = cv.morphologyEx(
      cv.morphologyEx(mask, cv.MORPH_OPEN, k),
      cv.MORPH_CLOSE,
      k,
    );
    final cleanPx = cv.countNonZero(clean);   /// DEBUG
    final (_, pngBytes) = cv.imencode('.png', clean);   /// DEBUG
    lastMask = pngBytes;                                /// DEBUG

    // 4. Contorni e scelta del candidato più circolare.
    final (contours, _) = cv.findContours(
      clean,
      cv.RETR_EXTERNAL,
      cv.CHAIN_APPROX_SIMPLE,
    );

    final minArea = math.pow(iod * 0.03, 2) * math.pi; // scarta puntini
    
    /// DEBUG
    var seen = 0;
    var candidates = 0;
    double bestCirc = 0;
    double bestScore = 0;
    double bestArea = 0;
    cv.Point2f? bestCenter;
    /// DEBUG

    for (var i = 0; i < contours.length; i++) {
      final c = contours[i];
      final area = cv.contourArea(c);
      if (area < minArea) continue;
      final perim = cv.arcLength(c, true);
      if (perim == 0) continue;
      final circularity = 4 * math.pi * area / (perim * perim);
      seen++;                                                         /// DEBUG
      if (circularity > bestCirc) bestCirc = circularity;             /// DEBUG
      if (circularity < _minCircularity) continue;

      candidates++;
      final score = circularity * area;
      if (score > bestScore) {
        bestScore = score;
        bestArea = area;
        final (center, _) = cv.minEnclosingCircle(c);
        bestCenter = center;
      }
    }

    final info =
        'ROI ${roiW}x$roiH px, iod ${iod.toStringAsFixed(0)}\n'
        'pixel verdi: $greenPx (dopo pulizia: $cleanPx)\n'
        'contorni validi per area: $seen\n'
        'miglior circolarità: ${bestCirc.toStringAsFixed(2)}';

    /// CONTROLLO 1: Nessun candidato
    if (bestCenter == null || bestArea <= 0) {
      lastDebug = info;
      return const MarkerResult.fail(MarkerFailure.notFound);
    }

    /// CONTROLLO 2: Più di un candidato
    if (candidates > 1) {
      lastDebug = '$info\nRilevati più pallini verdi: ambiguo';
      return const MarkerResult.fail(MarkerFailure.ambiguous);
    }

    final radiusEq = math.sqrt(bestArea / math.pi);

    /// CONTROLLO 3: Pallino tagliato dal bordo della ROI
    const margin = 3;
    if (bestCenter.x - radiusEq < margin ||
        bestCenter.y - radiusEq < margin ||
        bestCenter.x + radiusEq > roiW - margin ||
        bestCenter.y + radiusEq > roiH - margin) {
      lastDebug = '$info\nPallino troppo vicino al bordo dell\'area di ricerca';
      return const MarkerResult.fail(MarkerFailure.cutOff);
    }

    /// CONTROLLO 4: Dimensione plausibile rispetto agli occhi
    final ratio = radiusEq / iod;
    if (ratio < _minRatio || ratio > _maxRatio) {
      lastDebug =
          '$info\nDimensione non plausibile (r/iod ${ratio.toStringAsFixed(3)})';
      return const MarkerResult.fail(MarkerFailure.implausibleSize);
    }

    // 5. Calibrazione.
    final mmPerPx = markerDiameterMm / (radiusEq * 2);
    lastDebug = '$info\n'
        'raggio: ${radiusEq.toStringAsFixed(1)} px\n'
        'r/iod: ${ratio.toStringAsFixed(3)}\n'
        'mm/px: ${mmPerPx.toStringAsFixed(4)}';

    return MarkerResult.ok (
      Calibration(
        centerX: (x0 + bestCenter.x) / w,
        centerY: (y0 + bestCenter.y) / h,
        radiusPx: radiusEq,
        mmPerPx: mmPerPx,
      ),
    );
  }
}