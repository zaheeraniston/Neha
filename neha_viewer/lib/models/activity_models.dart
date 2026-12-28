import 'package:intl/intl.dart';

class PermissionStatusModel {
  final bool usageStats;
  final bool notificationListener;
  final bool accessibility;
  final bool callLog;
  final bool contacts;
  final bool batteryOptimization;
  final bool storageAccess;

  const PermissionStatusModel({
    required this.usageStats,
    required this.notificationListener,
    required this.accessibility,
    required this.callLog,
    required this.contacts,
    required this.batteryOptimization,
    this.storageAccess = false,
  });

  factory PermissionStatusModel.fromMap(Map<dynamic, dynamic> map) {
    return PermissionStatusModel(
      usageStats: map['usageStats'] == true,
      notificationListener: map['notificationListener'] == true,
      accessibility: map['accessibility'] == true,
      callLog: map['callLog'] == true,
      contacts: map['contacts'] == true,
      batteryOptimization: map['batteryOptimization'] == true,
      storageAccess: map['storageAccess'] == true,
    );
  }

  static const int totalPermissions = 7;

  bool get allGranted =>
      usageStats &&
      notificationListener &&
      accessibility &&
      callLog &&
      contacts &&
      batteryOptimization &&
      storageAccess;

  int get grantedCount =>
      (usageStats ? 1 : 0) +
      (notificationListener ? 1 : 0) +
      (accessibility ? 1 : 0) +
      (callLog ? 1 : 0) +
      (contacts ? 1 : 0) +
      (batteryOptimization ? 1 : 0) +
      (storageAccess ? 1 : 0);
}

class AppUsageSummary {
  final String packageName;
  final String appName;
  final int totalDurationSeconds;
  final int launchCount;
  final DateTime lastUsedTime;

  const AppUsageSummary({
    required this.packageName,
    required this.appName,
    required this.totalDurationSeconds,
    required this.launchCount,
    required this.lastUsedTime,
  });

  factory AppUsageSummary.fromMap(Map<dynamic, dynamic> map) {
    return AppUsageSummary(
      packageName: (map['packageName'] ?? '').toString(),
      appName: (map['appName'] ?? 'Unknown App').toString(),
      totalDurationSeconds: (map['totalDurationSeconds'] as num?)?.toInt() ?? 0,
      launchCount: (map['launchCount'] as num?)?.toInt() ?? 1,
      lastUsedTime: DateTime.fromMillisecondsSinceEpoch(
        (map['lastUsedTime'] as num?)?.toInt() ?? 0,
      ),
    );
  }
}

class AppSession {
  final String packageName;
  final String appName;
  final DateTime startTime;
  final DateTime endTime;
  final int durationSeconds;

  const AppSession({
    required this.packageName,
    required this.appName,
    required this.startTime,
    required this.endTime,
    required this.durationSeconds,
  });

  factory AppSession.fromMap(Map<dynamic, dynamic> map) {
    return AppSession(
      packageName: (map['packageName'] ?? '').toString(),
      appName: (map['appName'] ?? 'Unknown App').toString(),
      startTime: DateTime.fromMillisecondsSinceEpoch(
        (map['startTime'] as num?)?.toInt() ?? 0,
      ),
      endTime: DateTime.fromMillisecondsSinceEpoch(
        (map['endTime'] as num?)?.toInt() ?? 0,
      ),
      durationSeconds: (map['durationSeconds'] as num?)?.toInt() ?? 0,
    );
  }
}

class CallLogEntry {
  final int id;
  final String number;
  final String contactName;
  final String callType;
  final String callSource;
  final DateTime timestamp;
  final int durationSeconds;

  const CallLogEntry({
    required this.id,
    required this.number,
    required this.contactName,
    required this.callType,
    this.callSource = 'Phone',
    required this.timestamp,
    required this.durationSeconds,
  });

  factory CallLogEntry.fromMap(Map<dynamic, dynamic> map) {
    return CallLogEntry(
      id: (map['id'] as num?)?.toInt() ?? 0,
      number: (map['number'] ?? 'Unknown').toString(),
      contactName: (map['contactName'] ?? 'Unknown').toString(),
      callType: (map['callType'] ?? 'Incoming').toString(),
      callSource: (map['callSource'] ?? 'Phone').toString(),
      timestamp: DateTime.fromMillisecondsSinceEpoch(
        (map['timestamp'] as num?)?.toInt() ?? 0,
      ),
      durationSeconds: (map['durationSeconds'] as num?)?.toInt() ?? 0,
    );
  }
}

class MessageLogEntry {
  final int id;
  final String packageName;
  final String appName;
  final String sender;
  final String message;
  final String? conversationTitle;
  final String source;
  final DateTime timestamp;
  final String dateStr;

  const MessageLogEntry({
    required this.id,
    required this.packageName,
    required this.appName,
    required this.sender,
    required this.message,
    this.conversationTitle,
    this.source = 'Notification',
    required this.timestamp,
    required this.dateStr,
  });

  factory MessageLogEntry.fromMap(Map<dynamic, dynamic> map) {
    return MessageLogEntry(
      id: (map['id'] as num?)?.toInt() ?? 0,
      packageName: (map['packageName'] ?? '').toString(),
      appName: (map['appName'] ?? 'App').toString(),
      sender: (map['sender'] ?? 'Unknown').toString(),
      message: (map['message'] ?? '').toString(),
      conversationTitle: map['conversationTitle']?.toString(),
      source: (map['source'] ?? 'Notification').toString(),
      timestamp: DateTime.fromMillisecondsSinceEpoch(
        (map['timestamp'] as num?)?.toInt() ?? 0,
      ),
      dateStr: (map['dateStr'] ?? '').toString(),
    );
  }
}

class ActivityEventEntry {
  final int id;
  final String packageName;
  final String appName;
  final String eventType;
  final String title;
  final String details;
  final DateTime timestamp;

  const ActivityEventEntry({
    required this.id,
    required this.packageName,
    required this.appName,
    required this.eventType,
    required this.title,
    required this.details,
    required this.timestamp,
  });

  factory ActivityEventEntry.fromMap(Map<dynamic, dynamic> map) {
    return ActivityEventEntry(
      id: (map['id'] as num?)?.toInt() ?? 0,
      packageName: (map['packageName'] ?? '').toString(),
      appName: (map['appName'] ?? 'App').toString(),
      eventType: (map['eventType'] ?? 'Action').toString(),
      title: (map['title'] ?? '').toString(),
      details: (map['details'] ?? '').toString(),
      timestamp: DateTime.fromMillisecondsSinceEpoch(
        (map['timestamp'] as num?)?.toInt() ?? 0,
      ),
    );
  }
}

class DeletedItemEntry {
  final int id;
  final String packageName;
  final String appName;
  final String itemType;
  final String senderOrChat;
  final String content;
  final String? mediaPath;
  final DateTime timestamp;

  const DeletedItemEntry({
    required this.id,
    required this.packageName,
    required this.appName,
    required this.itemType,
    required this.senderOrChat,
    required this.content,
    this.mediaPath,
    required this.timestamp,
  });

  factory DeletedItemEntry.fromMap(Map<dynamic, dynamic> map) {
    return DeletedItemEntry(
      id: (map['id'] as num?)?.toInt() ?? 0,
      packageName: (map['packageName'] ?? '').toString(),
      appName: (map['appName'] ?? 'WhatsApp').toString(),
      itemType: (map['itemType'] ?? 'Deleted Message').toString(),
      senderOrChat: (map['senderOrChat'] ?? 'Unknown').toString(),
      content: (map['content'] ?? '').toString(),
      mediaPath: map['mediaPath']?.toString(),
      timestamp: DateTime.fromMillisecondsSinceEpoch(
        (map['timestamp'] as num?)?.toInt() ?? 0,
      ),
    );
  }
}

class ChatBubbleItem {
  final DateTime timestamp;
  final String sender;
  final String text;
  final bool isSelf;
  final bool isDeleted;
  final String source;
  final String? mediaPath;

  const ChatBubbleItem({
    required this.timestamp,
    required this.sender,
    required this.text,
    required this.isSelf,
    this.isDeleted = false,
    required this.source,
    this.mediaPath,
  });
}

class ChatConversation {
  final String appName;
  final String chatTitle;
  final List<ChatBubbleItem> items;
  final DateTime lastTimestamp;
  final int deletedCount;

  const ChatConversation({
    required this.appName,
    required this.chatTitle,
    required this.items,
    required this.lastTimestamp,
    required this.deletedCount,
  });

  bool get isGroup {
    final distinctSenders = items
        .where((i) => !i.isSelf && !i.isDeleted)
        .map((i) => i.sender)
        .toSet();
    return distinctSenders.length > 1 ||
        items.any((i) => i.sender != chatTitle && !i.isSelf);
  }
}

enum TimelineEventType { appSession, message, call, microEvent, deleted }

class TimelineItem {
  final TimelineEventType type;
  final DateTime timestamp;
  final String title;
  final String subtitle;
  final String badge;
  final String appName;
  final String packageName;
  final int? durationSeconds;

  const TimelineItem({
    required this.type,
    required this.timestamp,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.appName,
    required this.packageName,
    this.durationSeconds,
  });
}

class DailyActivityReport {
  final String dateStr;
  final int totalScreenTimeSeconds;
  final List<AppUsageSummary> appSummaries;
  final List<AppSession> appSessions;
  final List<CallLogEntry> callLogs;
  final List<MessageLogEntry> messageLogs;
  final List<ActivityEventEntry> activityEvents;
  final List<DeletedItemEntry> deletedItems;

  const DailyActivityReport({
    required this.dateStr,
    required this.totalScreenTimeSeconds,
    required this.appSummaries,
    required this.appSessions,
    required this.callLogs,
    required this.messageLogs,
    this.activityEvents = const [],
    this.deletedItems = const [],
  });

  factory DailyActivityReport.fromMap(Map<dynamic, dynamic> map) {
    final summariesRaw = (map['appSummaries'] as List<dynamic>?) ?? const [];
    final sessionsRaw = (map['appSessions'] as List<dynamic>?) ?? const [];
    final callsRaw = (map['callLogs'] as List<dynamic>?) ?? const [];
    final msgsRaw = (map['messageLogs'] as List<dynamic>?) ?? const [];
    final eventsRaw = (map['activityEvents'] as List<dynamic>?) ?? const [];
    final deletedRaw = (map['deletedItems'] as List<dynamic>?) ?? const [];

    return DailyActivityReport(
      dateStr: (map['dateStr'] ?? '').toString(),
      totalScreenTimeSeconds: (map['totalScreenTimeSeconds'] as num?)?.toInt() ?? 0,
      appSummaries: summariesRaw
          .map((e) => AppUsageSummary.fromMap(e as Map<dynamic, dynamic>))
          .toList(),
      appSessions: sessionsRaw
          .map((e) => AppSession.fromMap(e as Map<dynamic, dynamic>))
          .toList(),
      callLogs: callsRaw
          .map((e) => CallLogEntry.fromMap(e as Map<dynamic, dynamic>))
          .toList(),
      messageLogs: msgsRaw
          .map((e) => MessageLogEntry.fromMap(e as Map<dynamic, dynamic>))
          .toList(),
      activityEvents: eventsRaw
          .map((e) => ActivityEventEntry.fromMap(e as Map<dynamic, dynamic>))
          .toList(),
      deletedItems: deletedRaw
          .map((e) => DeletedItemEntry.fromMap(e as Map<dynamic, dynamic>))
          .toList(),
    );
  }

  List<CallLogEntry> get phoneCalls =>
      callLogs.where((c) => c.callSource == 'Phone').toList();

  List<CallLogEntry> get voipCalls =>
      callLogs.where((c) => c.callSource != 'Phone').toList();

  List<ChatConversation> buildConversations({String? appFilter}) {
    final map = <String, List<ChatBubbleItem>>{};
    final metaApp = <String, String>{};
    final metaTitle = <String, String>{};
    final deletedCounts = <String, int>{};

    String normalizeChatTitle(String rawSender, String? convTitle) {
      if (convTitle != null &&
          convTitle.trim().isNotEmpty &&
          !convTitle.startsWith('You ->')) {
        return convTitle.trim();
      }
      if (rawSender.startsWith('You -> ')) {
        return rawSender.substring(7).trim();
      }
      if (rawSender.contains(': ')) {
        return rawSender.split(': ').first.trim();
      }
      return rawSender.trim();
    }

    String extractBubbleSender(String rawSender, String chatTitle) {
      if (rawSender.startsWith('You -> ')) return 'You';
      if (rawSender.contains(': ')) {
        final parts = rawSender.split(': ');
        if (parts.length > 1) return parts.sublist(1).join(': ').trim();
      }
      return rawSender;
    }

    for (final m in messageLogs) {
      if (appFilter != null && appFilter != 'All' && m.appName != appFilter) {
        continue;
      }
      final title = normalizeChatTitle(m.sender, m.conversationTitle);
      final key = '${m.appName}|$title';
      metaApp[key] = m.appName;
      metaTitle[key] = title;
      final isSelf = m.source == 'Reply' || m.sender.startsWith('You ->');
      final bubbleSender = extractBubbleSender(m.sender, title);
      map.putIfAbsent(key, () => []).add(
            ChatBubbleItem(
              timestamp: m.timestamp,
              sender: bubbleSender,
              text: m.message,
              isSelf: isSelf,
              source: m.source,
            ),
          );
    }

    for (final d in deletedItems) {
      if (appFilter != null && appFilter != 'All' && d.appName != appFilter) {
        continue;
      }
      final title = normalizeChatTitle(d.senderOrChat, null);
      final key = '${d.appName}|$title';
      metaApp[key] = d.appName;
      metaTitle[key] = title;
      deletedCounts[key] = (deletedCounts[key] ?? 0) + 1;
      map.putIfAbsent(key, () => []).add(
            ChatBubbleItem(
              timestamp: d.timestamp,
              sender: d.senderOrChat,
              text: d.content,
              isSelf: false,
              isDeleted: true,
              source: d.itemType,
              mediaPath: d.mediaPath,
            ),
          );
    }

    final conversations = <ChatConversation>[];
    for (final entry in map.entries) {
      final list = entry.value..sort((a, b) => a.timestamp.compareTo(b.timestamp));
      conversations.add(
        ChatConversation(
          appName: metaApp[entry.key] ?? 'App',
          chatTitle: metaTitle[entry.key] ?? 'Chat',
          items: list,
          lastTimestamp: list.last.timestamp,
          deletedCount: deletedCounts[entry.key] ?? 0,
        ),
      );
    }
    conversations.sort((a, b) => b.lastTimestamp.compareTo(a.lastTimestamp));
    return conversations;
  }

  Map<String, dynamic> toJson() => {
        'dateStr': dateStr,
        'totalScreenTimeSeconds': totalScreenTimeSeconds,
        'appSummaries': appSummaries
            .map((e) => {
                  'packageName': e.packageName,
                  'appName': e.appName,
                  'totalDurationSeconds': e.totalDurationSeconds,
                  'launchCount': e.launchCount,
                  'lastUsedTime': e.lastUsedTime.millisecondsSinceEpoch,
                })
            .toList(),
        'appSessions': appSessions
            .map((e) => {
                  'packageName': e.packageName,
                  'appName': e.appName,
                  'startTime': e.startTime.millisecondsSinceEpoch,
                  'endTime': e.endTime.millisecondsSinceEpoch,
                  'durationSeconds': e.durationSeconds,
                })
            .toList(),
        'callLogs': callLogs
            .map((e) => {
                  'id': e.id,
                  'number': e.number,
                  'contactName': e.contactName,
                  'callType': e.callType,
                  'callSource': e.callSource,
                  'timestamp': e.timestamp.millisecondsSinceEpoch,
                  'durationSeconds': e.durationSeconds,
                })
            .toList(),
        'messageLogs': messageLogs
            .map((e) => {
                  'id': e.id,
                  'packageName': e.packageName,
                  'appName': e.appName,
                  'sender': e.sender,
                  'message': e.message,
                  'conversationTitle': e.conversationTitle,
                  'source': e.source,
                  'timestamp': e.timestamp.millisecondsSinceEpoch,
                  'dateStr': e.dateStr,
                })
            .toList(),
        'activityEvents': activityEvents
            .map((e) => {
                  'id': e.id,
                  'packageName': e.packageName,
                  'appName': e.appName,
                  'eventType': e.eventType,
                  'title': e.title,
                  'details': e.details,
                  'timestamp': e.timestamp.millisecondsSinceEpoch,
                })
            .toList(),
        'deletedItems': deletedItems
            .map((e) => {
                  'id': e.id,
                  'packageName': e.packageName,
                  'appName': e.appName,
                  'itemType': e.itemType,
                  'senderOrChat': e.senderOrChat,
                  'content': e.content,
                  'mediaPath': e.mediaPath,
                  'timestamp': e.timestamp.millisecondsSinceEpoch,
                })
            .toList(),
      };

  int get totalCallDurationSeconds =>
      callLogs.fold(0, (sum, c) => sum + c.durationSeconds);

  List<String> get availableAppNames {
    final names = <String>{};
    for (final s in appSummaries) {
      names.add(s.appName);
    }
    for (final m in messageLogs) {
      names.add(m.appName);
    }
    if (callLogs.isNotEmpty) {
      names.add('Phone Calls');
    }
    final list = names.toList()..sort();
    return list;
  }

  List<TimelineItem> buildTimeline({String? appFilter}) {
    final items = <TimelineItem>[];

    for (final s in appSessions) {
      if (appFilter != null && s.appName != appFilter) continue;
      items.add(
        TimelineItem(
          type: TimelineEventType.appSession,
          timestamp: s.startTime,
          title: 'Opened ${s.appName}',
          subtitle:
              '${DateFormat('hh:mm a').format(s.startTime)} - ${DateFormat('hh:mm a').format(s.endTime)}',
          badge: formatDurationShort(s.durationSeconds),
          appName: s.appName,
          packageName: s.packageName,
          durationSeconds: s.durationSeconds,
        ),
      );
    }

    for (final m in messageLogs) {
      if (appFilter != null && m.appName != appFilter) continue;
      final isReply = m.source == 'Reply' || m.sender.startsWith('You ->');
      items.add(
        TimelineItem(
          type: TimelineEventType.message,
          timestamp: m.timestamp,
          title: '${m.appName} • ${m.sender}',
          subtitle: m.message,
          badge: isReply ? 'Reply' : m.source,
          appName: m.appName,
          packageName: m.packageName,
        ),
      );
    }

    for (final e in activityEvents) {
      if (appFilter != null && e.appName != appFilter) continue;
      items.add(
        TimelineItem(
          type: TimelineEventType.microEvent,
          timestamp: e.timestamp,
          title: e.title,
          subtitle: e.details,
          badge: e.eventType,
          appName: e.appName,
          packageName: e.packageName,
        ),
      );
    }

    for (final c in callLogs) {
      if (appFilter != null &&
          appFilter != 'Phone Calls' &&
          appFilter != c.callSource) {
        continue;
      }
      items.add(
        TimelineItem(
          type: TimelineEventType.call,
          timestamp: c.timestamp,
          title: '${c.callSource} ${c.callType} • ${c.contactName}',
          subtitle: '${c.number} • Duration: ${formatDurationShort(c.durationSeconds)}',
          badge: c.callSource == 'Phone' ? c.callType : c.callSource,
          appName: c.callSource == 'Phone' ? 'Phone Calls' : c.callSource,
          packageName: 'com.android.dialer',
          durationSeconds: c.durationSeconds,
        ),
      );
    }

    for (final d in deletedItems) {
      if (appFilter != null && d.appName != appFilter) continue;
      items.add(
        TimelineItem(
          type: TimelineEventType.deleted,
          timestamp: d.timestamp,
          title: '${d.appName} • ${d.itemType} (${d.senderOrChat})',
          subtitle: d.content,
          badge: 'Deleted',
          appName: d.appName,
          packageName: d.packageName,
        ),
      );
    }

    items.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return items;
  }

  DailyActivityReport filterByApp(String? appName) {
    if (appName == null || appName == 'All Apps') return this;
    if (appName == 'Phone Calls') {
      return DailyActivityReport(
        dateStr: dateStr,
        totalScreenTimeSeconds: 0,
        appSummaries: const [],
        appSessions: const [],
        callLogs: phoneCalls,
        messageLogs: const [],
      );
    }
    final filteredSummaries =
        appSummaries.where((s) => s.appName == appName).toList();
    final filteredSessions =
        appSessions.where((s) => s.appName == appName).toList();
    final filteredMessages =
        messageLogs.where((m) => m.appName == appName).toList();
    final filteredEvents =
        activityEvents.where((e) => e.appName == appName).toList();
    final filteredDeleted =
        deletedItems.where((d) => d.appName == appName).toList();
    final filteredVoipCalls =
        callLogs.where((c) => c.callSource == appName).toList();
    final totalSec =
        filteredSummaries.fold(0, (sum, s) => sum + s.totalDurationSeconds);

    return DailyActivityReport(
      dateStr: dateStr,
      totalScreenTimeSeconds: totalSec,
      appSummaries: filteredSummaries,
      appSessions: filteredSessions,
      callLogs: filteredVoipCalls,
      messageLogs: filteredMessages,
      activityEvents: filteredEvents,
      deletedItems: filteredDeleted,
    );
  }
}

String formatDurationShort(int totalSeconds) {
  if (totalSeconds <= 0) return '0s';
  final hours = totalSeconds ~/ 3600;
  final minutes = (totalSeconds % 3600) ~/ 60;
  final seconds = totalSeconds % 60;

  if (hours > 0) {
    return '${hours}h ${minutes}m';
  } else if (minutes > 0) {
    return '${minutes}m ${seconds}s';
  }
  return '${seconds}s';
}

String formatDurationHuman(int totalSeconds) {
  if (totalSeconds <= 0) return '0 min';
  final hours = totalSeconds ~/ 3600;
  final minutes = (totalSeconds % 3600) ~/ 60;
  if (hours > 0) {
    return '$hours hr $minutes min';
  }
  if (minutes > 0) {
    return '$minutes min';
  }
  return '$totalSeconds sec';
}
