import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_application_1/features/evaluation/evaluation_controller.dart';
import 'package:flutter_application_1/models/eye_evaluation.dart';

void main() {
  group('EvaluationDraft.casScore', () {
    test('preserves captured image bytes for upload', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final bytes = Uint8List.fromList([1, 2, 3]);

      container
          .read(evaluationDraftProvider.notifier)
          .setPhoto('blob:camera-photo', null, bytes);
      final evaluation = container.read(evaluationDraftProvider).toEvaluation();

      expect(evaluation.photoBytes, same(bytes));
    });

    test('counts only positive grades and present CAS signs per eye', () {
      const draft = EvaluationDraft(
        od: EyeEvaluation(
          iperemiaCongiuntivale: 0,
          chemosiCongiuntivale: 1,
          edemaCaruncola: true,
          iperemiaPalpebrale: 3,
          edemaPalpebrale: null,
        ),
        os: EyeEvaluation(
          iperemiaCongiuntivale: 2,
          chemosiCongiuntivale: 0,
          edemaCaruncola: false,
          iperemiaPalpebrale: 0,
          edemaPalpebrale: 0,
        ),
        doloreRetrobulbare: true,
        doloreMovimentiOculari: false,
      );

      expect(draft.casScore(Eye.od), 4);
      expect(draft.casScore(Eye.os), 2);
    });

    test('returns zero when no CAS criteria are positive', () {
      const draft = EvaluationDraft(
        od: EyeEvaluation(
          iperemiaCongiuntivale: 0,
          chemosiCongiuntivale: 0,
          edemaCaruncola: false,
          iperemiaPalpebrale: 0,
          edemaPalpebrale: 0,
        ),
        os: EyeEvaluation(
          iperemiaCongiuntivale: 0,
          chemosiCongiuntivale: 0,
          edemaCaruncola: false,
          iperemiaPalpebrale: 0,
          edemaPalpebrale: 0,
        ),
        doloreRetrobulbare: false,
        doloreMovimentiOculari: false,
      );

      expect(draft.casScore(Eye.od), 0);
      expect(draft.casScore(Eye.os), 0);
    });

    test('includes both eye scores in the saved evaluation map', () {
      const draft = EvaluationDraft(
        od: EyeEvaluation(
          iperemiaCongiuntivale: 1,
          chemosiCongiuntivale: 0,
          edemaCaruncola: false,
          iperemiaPalpebrale: 2,
          edemaPalpebrale: 0,
        ),
        os: EyeEvaluation(
          iperemiaCongiuntivale: 0,
          chemosiCongiuntivale: 0,
          edemaCaruncola: true,
          iperemiaPalpebrale: 0,
          edemaPalpebrale: 0,
        ),
        doloreRetrobulbare: true,
        doloreMovimentiOculari: false,
      );

      final values = draft.toEvaluation().toMap();

      expect(values['cas_od'], 3);
      expect(values['cas_os'], 2);
    });
  });
}
