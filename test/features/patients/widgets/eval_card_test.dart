import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart' hide Evaluation;

import 'package:flutter_application_1/features/patients/widgets/eval_card.dart';
import 'package:flutter_application_1/models/evaluation.dart';
import 'package:flutter_application_1/models/eye_evaluation.dart';

void main() {
  testWidgets('shows the saved CAS for both eyes', (tester) async {
    final evaluation = Evaluation(
      id: 'evaluation-1',
      date: DateTime(2026, 12, 5),
      od: EyeEvaluation(),
      os: EyeEvaluation(),
      casOd: 3,
      casOs: 5,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: EvalCard(evaluation: evaluation, number: 1),
          ),
        ),
      ),
    );

    expect(find.text('CAS: 3/7'), findsOneWidget);
    expect(find.text('CAS: 5/7'), findsOneWidget);
  });
}
