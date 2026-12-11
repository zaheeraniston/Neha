import 'dart:async';
import 'package:flutter/foundation.dart';
import '../services/activity_service.dart';

class NehaSyncServer extends ChangeNotifier {
  static final NehaSyncServer instance = NehaSyncServer._();
  NehaSyncServer._();

  String currentCode = '000000';
  int secondsRemaining = 60;
  String localIp = '127.0.0.1';
  int port = 8765;
  bool isRunning = false;
  int connectedViewers = 0;

  Future<void> start({required ActivityService activityService, bool demoMode = false}) async {}
  Future<void> stop() async {}
  void setDemoMode(bool demo) {}
  String get qrPayload =>
      '{"ip":"$localIp","port":$port,"code":"$currentCode"}';
}
