import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/evaluation.dart';
import '../../models/eye_evaluation.dart';
import '../../shared/formatters.dart';
import '../../models/eye_boxes.dart';
import '../../models/calibration.dart';

class EvaluationDraft {
  const EvaluationDraft({
    this.photoPath,
    this.photoBytes,
    this.eyeBoxes,
    this.calibration,
    this.replacingEvaluationId,
    this.od = const EyeEvaluation(),
    this.os = const EyeEvaluation(),
    this.doloreRetrobulbare,
    this.doloreMovimentiOculari,
  });

  /// null = nessuna foto; '' = "continua senza foto" (solo debug).
  final String? photoPath;
  final Uint8List? photoBytes;
  final EyeBoxes? eyeBoxes;
  final Calibration? calibration;
  final String? replacingEvaluationId;
  final EyeEvaluation od;
  final EyeEvaluation os;
  final bool? doloreRetrobulbare;
  final bool? doloreMovimentiOculari;

  EyeEvaluation eye(Eye e) => e == Eye.od ? od : os;

  bool get symptomsComplete =>
      doloreRetrobulbare != null && doloreMovimentiOculari != null;

  int casScore(Eye e) {
    final evaluation = eye(e);
    return [
          evaluation.iperemiaCongiuntivale,
          evaluation.chemosiCongiuntivale,
          evaluation.iperemiaPalpebrale,
          evaluation.edemaPalpebrale,
        ].where((score) => score != null && score >= 1).length +
        (evaluation.edemaCaruncola == true ? 1 : 0) +
        (doloreRetrobulbare == true ? 1 : 0) +
        (doloreMovimentiOculari == true ? 1 : 0);
  }

  EvaluationDraft copyWith({
    EyeEvaluation? od,
    EyeEvaluation? os,
    bool? doloreRetrobulbare,
    bool? doloreMovimentiOculari,
  }) {
    return EvaluationDraft(
      photoPath: photoPath,
      photoBytes: photoBytes,
      eyeBoxes: eyeBoxes,
      calibration: calibration,
      replacingEvaluationId: replacingEvaluationId,
      od: od ?? this.od,
      os: os ?? this.os,
      doloreRetrobulbare: doloreRetrobulbare ?? this.doloreRetrobulbare,
      doloreMovimentiOculari:
          doloreMovimentiOculari ?? this.doloreMovimentiOculari,
    );
  }

  Evaluation toEvaluation() => Evaluation(
    id: 'e_${newId()}',
    date: DateTime.now(),
    photoPath: photoPath,
    photoBytes: photoBytes,
    eyeBoxes: eyeBoxes,
    calibration: calibration,
    od: od,
    os: os,
    doloreRetrobulbare: doloreRetrobulbare,
    doloreMovimentiOculari: doloreMovimentiOculari,
    casOd: casScore(Eye.od),
    casOs: casScore(Eye.os),
  );
}

class EvaluationDraftController extends Notifier<EvaluationDraft> {
  @override
  EvaluationDraft build() => const EvaluationDraft();

  void reset({String? replacingEvaluationId}) {
    state = EvaluationDraft(replacingEvaluationId: replacingEvaluationId);
  }

  /// Una nuova foto sostituisce anche i box della precedente.
  void setPhoto(
    String path, [
    EyeBoxes? boxes,
    Uint8List? bytes,
    Calibration? calibration,
  ]) {
    state = EvaluationDraft(
      photoPath: path,
      photoBytes: bytes,
      eyeBoxes: boxes,
      calibration: calibration,
      replacingEvaluationId: state.replacingEvaluationId,
      od: state.od,
      os: state.os,
      doloreRetrobulbare: state.doloreRetrobulbare,
      doloreMovimentiOculari: state.doloreMovimentiOculari,
    );
  }

  void _setEye(Eye e, EyeEvaluation value) {
    state = e == Eye.od ? state.copyWith(od: value) : state.copyWith(os: value);
  }

  void setGrade(Eye e, GradeField field, int value) =>
      _setEye(e, state.eye(e).withGrade(field, value));

  void setEdemaCaruncola(Eye e, bool value) =>
      _setEye(e, state.eye(e).withEdemaCaruncola(value));

  void setMrd1(Eye e, double? value) =>
      _setEye(e, state.eye(e).withMrd1(value));

  void setMrd2(Eye e, double? value) =>
      _setEye(e, state.eye(e).withMrd2(value));

  void setDoloreRetrobulbare(bool v) =>
      state = state.copyWith(doloreRetrobulbare: v);

  void setDoloreMovimentiOculari(bool v) =>
      state = state.copyWith(doloreMovimentiOculari: v);
}

final evaluationDraftProvider =
    NotifierProvider<EvaluationDraftController, EvaluationDraft>(
      EvaluationDraftController.new,
    );
