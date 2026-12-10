/// Risultato del rilevamento del pallino di calibrazione.
class Calibration {
  const Calibration({
    required this.centerX, // frazione 0..1 della larghezza
    required this.centerY, // frazione 0..1 dell'altezza
    required this.radiusPx,
    required this.mmPerPx,
  });

  final double centerX, centerY, radiusPx, mmPerPx;

  Map<String, dynamic> toMap() => {
        'centerX': centerX,
        'centerY': centerY,
        'radiusPx': radiusPx,
        'mmPerPx': mmPerPx,
      };

  factory Calibration.fromMap(Map<String, dynamic> m) => Calibration(
        centerX: (m['centerX'] as num).toDouble(),
        centerY: (m['centerY'] as num).toDouble(),
        radiusPx: (m['radiusPx'] as num).toDouble(),
        mmPerPx: (m['mmPerPx'] as num).toDouble(),
      );
}