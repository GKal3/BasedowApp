import 'package:flutter_riverpod/flutter_riverpod.dart';

enum AppModel { simpleCamera, liveGuideCamera, markerCamera }

class AppModelController extends Notifier<AppModel> {
  @override
  AppModel build() => AppModel.liveGuideCamera;

  void select(AppModel model) => state = model;
}

final appModelProvider = NotifierProvider<AppModelController, AppModel>(
  AppModelController.new,
);
