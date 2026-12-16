import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth_repository.dart';
import 'patient_repository.dart';
import 'supabase_auth_repository.dart';
import 'supabase_patient_repository.dart';
import '../features/evaluation/eye_detector.dart';
import '../features/evaluation/marker_detector.dart';
import '../features/evaluation/image_quality.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => SupabaseAuthRepository(),
);

final patientRepositoryProvider = Provider<PatientRepository>(
  (ref) => SupabasePatientRepository(),
);

final eyeDetectorProvider = Provider<EyeDetector>((ref) {
  final d = MlKitEyeDetector();
  ref.onDispose(d.dispose);
  return d;
});

final markerDetectorProvider = Provider<MarkerDetector>(
  (ref) => OpenCvMarkerDetector(),
);

final imageQualityProvider = Provider<ImageQualityAssessor>(
  (ref) => OpenCvQualityAssessor(),
);