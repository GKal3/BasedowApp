import 'dart:math' as math;
import 'package:opencv_dart/opencv_dart.dart' as cv;

import '../../models/calibration.dart';
import '../../models/eye_boxes.dart';
import 'dart:typed_data';

abstract class MarkerDetector {
  /// Cerca il pallino verde sulla fronte. Null se non lo trova.
  Future<Calibration?> detect(String photoPath, EyeBoxes boxes);
}

class OpenCvMarkerDetector implements MarkerDetector {
  /// DIAMETRO REALE DEL PALLINO DA CONFERMARE
  static const markerDiameterMm = 14.0;

  // Verde in HSV OpenCV (H 0..179). Da tarare con le tue foto.
  static const _hLow = 40, _hHigh = 85;
  static const _sLow = 110, _vLow = 60;

  static const _minCircularity = 0.7;

  /// DEBUG
  static String lastDebug = '';
  static Uint8List? lastMask;

  @override
  Future<Calibration?> detect(String photoPath, EyeBoxes boxes) async {
    final img = cv.imread(photoPath);
    if (img.isEmpty) {
      lastDebug = 'Immagine non letta';   /// DEBUG
      return null;
    }
    final w = img.cols, h = img.rows;

    // 1. ROI: fascia sopra gli occhi, centrata tra i due.
    final od = boxes.od, os = boxes.os;
    final odCx = (od.left + od.width / 2) * w, odCy = (od.top + od.height / 2) * h;
    final osCx = (os.left + os.width / 2) * w, osCy = (os.top + os.height / 2) * h;
    final iod = math.sqrt(math.pow(odCx - osCx, 2) + math.pow(odCy - osCy, 2));
    final midX = (odCx + osCx) / 2, midY = (odCy + osCy) / 2;

    final x0 = (midX - iod).clamp(0, w - 1).toInt();
    final x1 = (midX + iod).clamp(1, w).toInt();
    final y0 = (midY - 2.2 * iod).clamp(0, h - 1).toInt();
    final y1 = (midY - 0.4 * iod).clamp(1, h).toInt();
    if (x1 - x0 < 10 || y1 - y0 < 10) {
      lastDebug = 'ROI troppo piccola';   /// DEBUG
      return null;
    }

    final roi = img.region(cv.Rect(x0, y0, x1 - x0, y1 - y0));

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
    double bestScore = 0;
    cv.Point2f? bestCenter;
    double bestRadius = 0;

    var seen = 0;           /// DEBUG
    double bestCirc = 0;    /// DEBUG

    double bestArea = 0;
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
      final score = circularity * area;
      if (score > bestScore) {
        bestScore = score;
        bestArea = area;
        final (center, radius) = cv.minEnclosingCircle(c);
        bestCenter = center;
        bestRadius = radius;
      }
    }
    /*
    if (bestCenter == null || bestRadius <= 0) {
      debugPrint('MarkerDetector: pallino non trovato');
      return null;
    }
    
    // 5. Calibrazione.
    final mmPerPx = markerDiameterMm / (bestRadius * 2);
    debugPrint('MarkerDetector: raggio ${bestRadius.toStringAsFixed(1)} px, '
        '${mmPerPx.toStringAsFixed(4)} mm/px');

    */

    final info =
        'ROI ${x1 - x0}x${y1 - y0} px, iod ${iod.toStringAsFixed(0)}\n'
        'pixel verdi: $greenPx (dopo pulizia: $cleanPx)\n'
        'contorni validi per area: $seen\n'
        'miglior circolarità: ${bestCirc.toStringAsFixed(2)}';

    if (bestCenter == null || bestRadius <= 0) {
      lastDebug = info;
      return null;
    }

    final radiusEq = math.sqrt(bestArea / math.pi);
    final mmPerPx = markerDiameterMm / (radiusEq * 2);

    lastDebug = '$info\n'
        'raggio: ${radiusEq.toStringAsFixed(1)} px\n'
        'mm/px: ${mmPerPx.toStringAsFixed(4)}';

    return Calibration(
      centerX: (x0 + bestCenter.x) / w,
      centerY: (y0 + bestCenter.y) / h,
      radiusPx: radiusEq,
      mmPerPx: mmPerPx,
    );
  }
}