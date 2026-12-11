import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../models/activity_models.dart';

class ActivityService {
  static const MethodChannel _channel = MethodChannel('com.neha.app/activity');

  Future<PermissionStatusModel> checkPermissions() async {
    try {
      final result = await _channel.invokeMethod<Map<dynamic, dynamic>>('checkPermissions');
      if (result != null) {
        return PermissionStatusModel.fromMap(result);
      }
    } catch (_) {}
    return const PermissionStatusModel(
      usageStats: false,
      notificationListener: false,
      accessibility: false,
      callLog: false,
      contacts: false,
      batteryOptimization: false,
    );
  }

  Future<void> openUsageSettings() async {
    await _channel.invokeMethod('openUsageSettings');
  }

  Future<void> openNotificationSettings() async {
    await _channel.invokeMethod('openNotificationSettings');
  }

  Future<void> openAccessibilitySettings() async {
    await _channel.invokeMethod('openAccessibilitySettings');
  }

  Future<void> requestIgnoreBatteryOptimization() async {
    await _channel.invokeMethod('requestIgnoreBatteryOptimization');
  }

  Future<void> openAllFilesSettings() async {
    await _channel.invokeMethod('openAllFilesSettings');
  }

  Future<void> requestCallAndContactsPermissions() async {
    await _channel.invokeMethod('requestRuntimePermissions');
  }

  Future<DailyActivityReport> getDailyReport(DateTime date) async {
    final dateStr = DateFormat('yyyy-MM-dd').format(date);
    final result = await _channel.invokeMethod<Map<dynamic, dynamic>>(
      'getDailyReport',
      {'dateStr': dateStr},
    );
    if (result == null) {
      return DailyActivityReport(
        dateStr: dateStr,
        totalScreenTimeSeconds: 0,
        appSummaries: const [],
        appSessions: const [],
        callLogs: const [],
        messageLogs: const [],
      );
    }
    return DailyActivityReport.fromMap(result);
  }

  Future<void> clearMessageLogs() async {
    await _channel.invokeMethod('clearMessageLogs');
  }

  Future<void> openPdfFile(String path) async {
    await _channel.invokeMethod('openPdfFile', {'path': path, 'mimeType': 'application/pdf'});
  }

  Future<void> openLocalFile(String path, {String mimeType = '*/*'}) async {
    await _channel.invokeMethod('openLocalFile', {'path': path, 'mimeType': mimeType});
  }

  /// Generates realistic sample data for previewing the dashboard & PDF report
  /// before permissions or real daily activity accumulate.
  DailyActivityReport generateDemoReport(DateTime date) {
    final dateStr = DateFormat('yyyy-MM-dd').format(date);
    final base = DateTime(date.year, date.month, date.day);

    final summaries = [
      AppUsageSummary(
        packageName: 'com.whatsapp',
        appName: 'WhatsApp',
        totalDurationSeconds: 5120,
        launchCount: 28,
        lastUsedTime: base.add(const Duration(hours: 21, minutes: 40)),
      ),
      AppUsageSummary(
        packageName: 'com.facebook.orca',
        appName: 'Messenger',
        totalDurationSeconds: 2640,
        launchCount: 14,
        lastUsedTime: base.add(const Duration(hours: 20, minutes: 15)),
      ),
      AppUsageSummary(
        packageName: 'com.instagram.android',
        appName: 'Instagram',
        totalDurationSeconds: 3480,
        launchCount: 19,
        lastUsedTime: base.add(const Duration(hours: 22, minutes: 5)),
      ),
      AppUsageSummary(
        packageName: 'com.google.android.youtube',
        appName: 'YouTube',
        totalDurationSeconds: 4200,
        launchCount: 8,
        lastUsedTime: base.add(const Duration(hours: 19, minutes: 30)),
      ),
      AppUsageSummary(
        packageName: 'com.android.chrome',
        appName: 'Chrome',
        totalDurationSeconds: 1560,
        launchCount: 11,
        lastUsedTime: base.add(const Duration(hours: 16, minutes: 50)),
      ),
    ];

    final sessions = [
      AppSession(
        packageName: 'com.whatsapp',
        appName: 'WhatsApp',
        startTime: base.add(const Duration(hours: 9, minutes: 10)),
        endTime: base.add(const Duration(hours: 9, minutes: 28)),
        durationSeconds: 1080,
      ),
      AppSession(
        packageName: 'com.facebook.orca',
        appName: 'Messenger',
        startTime: base.add(const Duration(hours: 11, minutes: 5)),
        endTime: base.add(const Duration(hours: 11, minutes: 25)),
        durationSeconds: 1200,
      ),
      AppSession(
        packageName: 'com.google.android.youtube',
        appName: 'YouTube',
        startTime: base.add(const Duration(hours: 14, minutes: 0)),
        endTime: base.add(const Duration(hours: 15, minutes: 10)),
        durationSeconds: 4200,
      ),
      AppSession(
        packageName: 'com.instagram.android',
        appName: 'Instagram',
        startTime: base.add(const Duration(hours: 18, minutes: 15)),
        endTime: base.add(const Duration(hours: 19, minutes: 13)),
        durationSeconds: 3480,
      ),
      AppSession(
        packageName: 'com.whatsapp',
        appName: 'WhatsApp',
        startTime: base.add(const Duration(hours: 21, minutes: 0)),
        endTime: base.add(const Duration(hours: 21, minutes: 40)),
        durationSeconds: 2400,
      ),
    ];

    final calls = [
      CallLogEntry(
        id: 1,
        number: '+91 98765 43210',
        contactName: 'Rahul Sharma',
        callType: 'Outgoing',
        callSource: 'Phone',
        timestamp: base.add(const Duration(hours: 10, minutes: 32)),
        durationSeconds: 485,
      ),
      CallLogEntry(
        id: 2,
        number: 'WhatsApp',
        contactName: 'Priya Verma',
        callType: 'Voice Call',
        callSource: 'WhatsApp',
        timestamp: base.add(const Duration(hours: 13, minutes: 45)),
        durationSeconds: 920,
      ),
      CallLogEntry(
        id: 3,
        number: 'WhatsApp',
        contactName: 'Ananya Roy',
        callType: 'Missed Video',
        callSource: 'WhatsApp',
        timestamp: base.add(const Duration(hours: 15, minutes: 10)),
        durationSeconds: 0,
      ),
      CallLogEntry(
        id: 4,
        number: '+91 99887 76655',
        contactName: 'Office Desk',
        callType: 'Missed',
        callSource: 'Phone',
        timestamp: base.add(const Duration(hours: 16, minutes: 12)),
        durationSeconds: 0,
      ),
    ];

    final messages = [
      MessageLogEntry(
        id: 1,
        packageName: 'com.whatsapp',
        appName: 'WhatsApp',
        sender: 'Rahul Sharma',
        message: 'Bhai, aaj shaam ko 6 baje milte hain?',
        source: 'Notification',
        timestamp: base.add(const Duration(hours: 9, minutes: 12)),
        dateStr: dateStr,
      ),
      MessageLogEntry(
        id: 2,
        packageName: 'com.whatsapp',
        appName: 'WhatsApp',
        sender: 'You -> Rahul Sharma',
        message: 'Haan done bhai, 6 baje cafe pe milte hain.',
        source: 'Reply',
        timestamp: base.add(const Duration(hours: 9, minutes: 13)),
        dateStr: dateStr,
      ),
      MessageLogEntry(
        id: 3,
        packageName: 'com.facebook.orca',
        appName: 'Messenger',
        sender: 'Ananya Roy',
        message: 'Sent you the project presentation PDF, check it once.',
        source: 'Notification',
        timestamp: base.add(const Duration(hours: 11, minutes: 8)),
        dateStr: dateStr,
      ),
      MessageLogEntry(
        id: 4,
        packageName: 'com.whatsapp',
        appName: 'WhatsApp',
        sender: 'Priya Verma',
        message: 'Call me whenever you are free!',
        source: 'Notification',
        timestamp: base.add(const Duration(hours: 13, minutes: 40)),
        dateStr: dateStr,
      ),
      MessageLogEntry(
        id: 5,
        packageName: 'com.instagram.android',
        appName: 'Instagram',
        sender: 'aman_clicks',
        message: 'Shared a reel with you.',
        source: 'In-App',
        timestamp: base.add(const Duration(hours: 18, minutes: 22)),
        dateStr: dateStr,
      ),
    ];

    final microEvents = [
      ActivityEventEntry(
        id: 1,
        packageName: 'com.whatsapp',
        appName: 'WhatsApp',
        eventType: 'Reply',
        title: 'Replied in WhatsApp to Rahul Sharma',
        details: 'Haan done bhai, 6 baje cafe pe milte hain.',
        timestamp: base.add(const Duration(hours: 9, minutes: 13)),
      ),
      ActivityEventEntry(
        id: 2,
        packageName: 'com.android.chrome',
        appName: 'Chrome',
        eventType: 'Search',
        title: 'Searched in Chrome',
        details: 'best restaurants near me',
        timestamp: base.add(const Duration(hours: 16, minutes: 42)),
      ),
    ];

    final deletedItems = [
      DeletedItemEntry(
        id: 1,
        packageName: 'com.whatsapp',
        appName: 'WhatsApp',
        itemType: 'Deleted Message',
        senderOrChat: 'Rahul Sharma',
        content: 'Recovered: Meet me at 7 PM instead of 6 PM.',
        timestamp: base.add(const Duration(hours: 12, minutes: 18)),
      ),
      DeletedItemEntry(
        id: 2,
        packageName: 'com.whatsapp',
        appName: 'WhatsApp',
        itemType: 'Deleted Media',
        senderOrChat: 'Priya Verma',
        content: 'Recovered: Photo (01:20 PM) deleted by sender',
        timestamp: base.add(const Duration(hours: 13, minutes: 25)),
      ),
      DeletedItemEntry(
        id: 3,
        packageName: 'com.whatsapp',
        appName: 'WhatsApp',
        itemType: 'Deleted Chat',
        senderOrChat: 'Temp Group',
        content: 'User action: Delete chat',
        timestamp: base.add(const Duration(hours: 17, minutes: 5)),
      ),
    ];

    return DailyActivityReport(
      dateStr: dateStr,
      totalScreenTimeSeconds: summaries.fold(0, (s, e) => s + e.totalDurationSeconds),
      appSummaries: summaries,
      appSessions: sessions,
      callLogs: calls,
      messageLogs: messages,
      activityEvents: microEvents,
      deletedItems: deletedItems,
    );
  }
}
