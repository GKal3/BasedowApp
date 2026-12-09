import 'package:flutter_riverpod/flutter_riverpod.dart';

enum AppModel { simpleCamera, currentCamera, futureImplementation }

class AppModelController extends Notifier<AppModel> {
  @override
  AppModel build() => AppModel.currentCamera;

  void select(AppModel model) => state = model;
}

final appModelProvider = NotifierProvider<AppModelController, AppModel>(
  AppModelController.new,
);
