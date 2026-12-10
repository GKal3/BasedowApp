import 'dart:typed_data';

import 'eye_evaluation.dart';
import 'eye_boxes.dart';
import 'calibration.dart';

/// Valutazione salvata di un paziente.
class Evaluation {
  const Evaluation({
    required this.id,
    required this.date,
    required this.od,
    required this.os,
    this.photoPath,
    this.photoBytes,
    this.eyeBoxes,
    this.calibration,
    this.doloreRetrobulbare,
    this.doloreMovimentiOculari,
    this.casOd,
    this.casOs,
  });

  final String id;
  final DateTime date;

  /// Percorso locale della foto. Con un backend diventerà il path nello storage.
  final String? photoPath;

  /// Bytes della foto acquisita, usati per upload anche sul web.
  final Uint8List? photoBytes;
  final EyeBoxes? eyeBoxes;
  final Calibration? calibration;
  final EyeEvaluation od;
  final EyeEvaluation os;
  final bool? doloreRetrobulbare;
  final bool? doloreMovimentiOculari;
  final int? casOd;
  final int? casOs;

  EyeEvaluation eye(Eye e) => e == Eye.od ? od : os;

  bool isOnDay(DateTime day) =>
      date.year == day.year && date.month == day.month && date.day == day.day;

  // Mappa per la tabella `evaluations`. `patient_id` lo aggiunge il repository.
  Map<String, dynamic> toMap() => {
    'id': id,
    'date': date.toUtc().toIso8601String(),
    'photo_path': photoPath,
    'od': od.toMap(),
    'os': os.toMap(),
    'dolore_retrobulbare': doloreRetrobulbare,
    'dolore_movimenti_oculari': doloreMovimentiOculari,
    'cas_od': casOd,
    'cas_os': casOs,
    'calibration': calibration?.toMap(),
  };

  factory Evaluation.fromMap(Map<String, dynamic> m) => Evaluation(
    id: m['id'] as String,
    date: DateTime.parse(m['date'] as String).toLocal(),
    photoPath: m['photo_path'] as String?,
    od: EyeEvaluation.fromMap(m['od'] as Map<String, dynamic>),
    os: EyeEvaluation.fromMap(m['os'] as Map<String, dynamic>),
    doloreRetrobulbare: m['dolore_retrobulbare'] as bool?,
    doloreMovimentiOculari: m['dolore_movimenti_oculari'] as bool?,
    casOd: m['cas_od'] as int?,
    casOs: m['cas_os'] as int?,
    calibration: m['calibration'] == null
      ? null
      : Calibration.fromMap(m['calibration'] as Map<String, dynamic>),
  );
}
