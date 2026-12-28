import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/activity_models.dart';
import '../services/activity_service.dart';

class NehaSyncServer extends ChangeNotifier {
  static final NehaSyncServer instance = NehaSyncServer._();
  NehaSyncServer._();

  String currentCode = '000000';
  int secondsRemaining = 60;
  String localIp = '127.0.0.1';
  String deviceId = 'neha_web';
  int port = 8765;
  bool isRunning = false;
  bool cloudSynced = false;
  int connectedViewers = 0;

  Future<void> start({required ActivityService activityService, bool demoMode = false}) async {}
  Future<void> ensureCloudReady() async {}
  Future<void> stop() async {}
  Future<void> syncDateReport(DateTime date) async {}
  Future<void> syncLoadedReport(DailyActivityReport report, DateTime date) async {}
  void setDemoMode(bool demo) {}
  String get qrPayload =>
      '{"app":"neha","deviceId":"$deviceId","ip":"$localIp","port":$port,"code":"$currentCode"}';
}
