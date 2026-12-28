import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../main.dart';
import '../models/activity_models.dart';
import '../services/viewer_client_service.dart';
import 'connect_screen.dart';
import 'viewer_chat_thread_screen.dart';
import 'viewer_pdf_tab.dart';

class ViewerHomeScreen extends StatefulWidget {
  const ViewerHomeScreen({super.key});

  @override
  State<ViewerHomeScreen> createState() => _ViewerHomeScreenState();
}

class _ViewerHomeScreenState extends State<ViewerHomeScreen> {
  final ViewerClientService _client = ViewerClientService.instance;
  int _currentTab = 0;
  int _loadToken = 0;
  DateTime _selectedDate = DateTime.now();
  bool _loading = true;
  String? _error;

  late DailyActivityReport _report;

  @override
  void initState() {
    super.initState();
    _report = DailyActivityReport(
      dateStr: DateFormat('yyyy-MM-dd').format(_selectedDate),
      totalScreenTimeSeconds: 0,
      appSummaries: const [],
      appSessions: const [],
      callLogs: const [],
      messageLogs: const [],
    );
    _loadReport();
  }

  Future<void> _loadReport() async {
    final token = ++_loadToken;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final r = await _client.fetchReport(_selectedDate);
      if (!mounted || token != _loadToken) return;
      setState(() {
        _report = r;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || token != _loadToken) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(now.year - 2),
      lastDate: now,
    );
    if (picked != null && picked != _selectedDate) {
      setState(() => _selectedDate = picked);
      _loadReport();
    }
  }

  void _shiftDate(int delta) {
    final next = _selectedDate.add(Duration(days: delta));
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    final nextDate = DateTime(next.year, next.month, next.day);
    if (nextDate.isAfter(todayDate)) return;
    setState(() => _selectedDate = next);
    _loadReport();
  }

  Future<void> _confirmDisconnect() async {
    final shouldDisconnect = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Disconnect Neha?'),
        content: const Text(
          'You will stay connected until you disconnect. Disconnect now?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Disconnect'),
          ),
        ],
      ),
    );
    if (shouldDisconnect != true || !mounted) return;
    await _client.disconnect();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const ConnectScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isToday = DateUtils.isSameDay(_selectedDate, DateTime.now());

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.asset(
                'assets/icon/neha_viewer_logo.png',
                width: 32,
                height: 32,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Neha Viewer',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
                ),
                Text(
                  '${_client.isCloudMode ? 'Cloud' : 'LAN'} Connected: ${_client.deviceName}',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.green.shade700,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: Theme.of(context).brightness == Brightness.dark
                ? 'Switch to Light Mode'
                : 'Switch to Dark Mode',
            onPressed: () {
              viewerThemeMode.value =
                  Theme.of(context).brightness == Brightness.dark
                      ? ThemeMode.light
                      : ThemeMode.dark;
            },
            icon: Icon(
              Theme.of(context).brightness == Brightness.dark
                  ? Icons.light_mode_rounded
                  : Icons.dark_mode_rounded,
            ),
          ),
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loadReport,
            icon: const Icon(Icons.refresh_rounded),
          ),
          IconButton(
            tooltip: 'Disconnect',
            onPressed: _confirmDisconnect,
            icon: const Icon(Icons.link_off_rounded, color: Colors.red),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Row(
              children: [
                IconButton.filledTonal(
                  onPressed: () => _shiftDate(-1),
                  icon: const Icon(Icons.chevron_left_rounded),
                  visualDensity: VisualDensity.compact,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: InkWell(
                    onTap: _pickDate,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      height: 38,
                      decoration: BoxDecoration(
                        color: Theme.of(context).brightness == Brightness.dark
                            ? const Color(0xFF3A1833)
                            : const Color(0xFFFCE7F3),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Theme.of(context).brightness == Brightness.dark
                              ? const Color(0xFF9D174D)
                              : const Color(0xFFF9A8D4),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.calendar_month_rounded, size: 16),
                          const SizedBox(width: 8),
                          Text(
                            isToday
                                ? 'Today, ${DateFormat('dd MMM yyyy').format(_selectedDate)}'
                                : DateFormat('EEE, dd MMM yyyy')
                                    .format(_selectedDate),
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  onPressed: isToday ? null : () => _shiftDate(1),
                  icon: const Icon(Icons.chevron_right_rounded),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
          ),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.wifi_off_rounded,
                            size: 48, color: Colors.red),
                        const SizedBox(height: 12),
                        Text(_error!, textAlign: TextAlign.center),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: _loadReport,
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              : switch (_currentTab) {
                  0 => _ViewerDashboardTab(
                      report: _report,
                      onExportPdf: () => setState(() => _currentTab = 5),
                    ),
                  1 => _ViewerTimelineTab(report: _report),
                  2 => _ViewerMessagesTab(
                      report: _report,
                      client: _client,
                    ),
                  3 => _ViewerCallsTab(calls: _report.callLogs),
                  4 => _ViewerDeletedTab(
                      deletedItems: _report.deletedItems,
                      client: _client,
                    ),
                  _ => ViewerPdfTab(
                      report: _report,
                      selectedDate: _selectedDate,
                      onPickDate: _pickDate,
                    ),
                },
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentTab,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        onDestinationSelected: (idx) => setState(() => _currentTab = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.timeline_outlined),
            selectedIcon: Icon(Icons.timeline_rounded),
            label: 'Timeline',
          ),
          NavigationDestination(
            icon: Icon(Icons.chat_bubble_outline_rounded),
            selectedIcon: Icon(Icons.chat_bubble_rounded),
            label: 'Msgs',
          ),
          NavigationDestination(
            icon: Icon(Icons.call_outlined),
            selectedIcon: Icon(Icons.call_rounded),
            label: 'Calls',
          ),
          NavigationDestination(
            icon: Icon(Icons.delete_sweep_outlined),
            selectedIcon: Icon(Icons.delete_sweep_rounded),
            label: 'Deleted',
          ),
          NavigationDestination(
            icon: Icon(Icons.picture_as_pdf_outlined),
            selectedIcon: Icon(Icons.picture_as_pdf_rounded),
            label: 'PDF',
          ),
        ],
      ),
    );
  }
}

class _ViewerDashboardTab extends StatelessWidget {
  final DailyActivityReport report;
  final VoidCallback onExportPdf;

  const _ViewerDashboardTab({required this.report, required this.onExportPdf});

  @override
  Widget build(BuildContext context) {
    final totalSec = report.totalScreenTimeSeconds;
    const palette = [
      Color(0xFFEC4899),
      Color(0xFF8B5CF6),
      Color(0xFF0D9488),
      Color(0xFFF59E0B),
      Color(0xFF0EA5E9),
      Color(0xFFF43F5E),
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFEC4899), Color(0xFFBE185D), Color(0xFF7C3AED)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFEC4899).withValues(alpha: 0.28),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'TOTAL SCREEN TIME',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.1,
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: onExportPdf,
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFFBE185D),
                      visualDensity: VisualDensity.compact,
                    ),
                    icon: const Icon(Icons.picture_as_pdf_rounded, size: 16),
                    label: const Text('Download PDF'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                formatDurationHuman(totalSec),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _StatPill(Icons.apps_rounded, '${report.appSummaries.length} Apps'),
                  _StatPill(Icons.chat_rounded, '${report.messageLogs.length} Msgs'),
                  _StatPill(Icons.call_rounded, '${report.callLogs.length} Calls'),
                  _StatPill(Icons.delete_sweep_rounded, '${report.deletedItems.length} Deleted'),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        ...report.appSummaries.asMap().entries.map((entry) {
          final idx = entry.key;
          final app = entry.value;
          final color = palette[idx % palette.length];
          final pct = totalSec > 0
              ? (app.totalDurationSeconds / totalSec).clamp(0.0, 1.0)
              : 0.0;
          return Card(
            elevation: 0,
            color: Theme.of(context).brightness == Brightness.dark
                ? Theme.of(context).colorScheme.surfaceContainerHigh
                : Colors.white,
            margin: const EdgeInsets.only(bottom: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: color.withValues(alpha: 0.28)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: color.withValues(alpha: 0.14),
                        child: Text(
                          app.appName.isNotEmpty
                              ? app.appName[0].toUpperCase()
                              : 'A',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: color,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              app.appName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                            ),
                            Text(
                              'Opened ${app.launchCount} times • ${(pct * 100).toStringAsFixed(1)}%',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        formatDurationShort(app.totalDurationSeconds),
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: color,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: pct,
                      minHeight: 7,
                      backgroundColor: color.withValues(alpha: 0.12),
                      valueColor: AlwaysStoppedAnimation<Color>(color),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}

class _StatPill extends StatelessWidget {
  final IconData icon;
  final String label;
  const _StatPill(this.icon, this.label);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 14),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _ViewerTimelineTab extends StatefulWidget {
  final DailyActivityReport report;
  const _ViewerTimelineTab({required this.report});

  @override
  State<_ViewerTimelineTab> createState() => _ViewerTimelineTabState();
}

class _ViewerTimelineTabState extends State<_ViewerTimelineTab> {
  String _filter = 'All';
  String _query = '';
  int _visibleLimit = 120;
  late List<TimelineItem> _allItems;

  @override
  void initState() {
    super.initState();
    _allItems = widget.report.buildTimeline();
  }

  @override
  void didUpdateWidget(covariant _ViewerTimelineTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.report != widget.report) {
      _allItems = widget.report.buildTimeline();
      _visibleLimit = 120;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final filtered = _allItems.where((item) {
      if (_filter == 'Apps' && item.type != TimelineEventType.appSession) {
        return false;
      }
      if (_filter == 'Messages' && item.type != TimelineEventType.message) {
        return false;
      }
      if (_filter == 'Calls' && item.type != TimelineEventType.call) {
        return false;
      }
      if (_filter == 'Deleted' && item.type != TimelineEventType.deleted) {
        return false;
      }
      if (_query.isNotEmpty) {
        final q = _query.toLowerCase();
        return item.title.toLowerCase().contains(q) ||
            item.subtitle.toLowerCase().contains(q);
      }
      return true;
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
          child: TextField(
            decoration: InputDecoration(
              hintText: 'Search apps, contacts, or messages...',
              prefixIcon: const Icon(Icons.search_rounded),
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Row(
            children: ['All', 'Apps', 'Messages', 'Calls', 'Deleted'].map((f) {
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(f),
                  selected: _filter == f,
                  onSelected: (_) => setState(() => _filter = f),
                ),
              );
            }).toList(),
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? const Center(child: Text('No timeline events for this date.'))
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
                  itemCount: filtered.length > _visibleLimit
                      ? _visibleLimit + 1
                      : filtered.length,
                  itemBuilder: (context, index) {
                    if (index == _visibleLimit) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: OutlinedButton.icon(
                          onPressed: () =>
                              setState(() => _visibleLimit += 120),
                          icon: const Icon(Icons.expand_more_rounded),
                          label: Text(
                            'Load More (${filtered.length - _visibleLimit} remaining)',
                          ),
                        ),
                      );
                    }
                    final item = filtered[index];
                    final (icon, color) = switch (item.type) {
                      TimelineEventType.appSession => (
                          Icons.apps_rounded,
                          theme.colorScheme.primary
                        ),
                      TimelineEventType.message => (
                          Icons.chat_bubble_rounded,
                          Colors.teal
                        ),
                      TimelineEventType.call => (
                          Icons.call_rounded,
                          Colors.deepOrange
                        ),
                      TimelineEventType.microEvent => (
                          Icons.search_rounded,
                          Colors.purple
                        ),
                      TimelineEventType.deleted => (
                          Icons.delete_forever_rounded,
                          Colors.red
                        ),
                    };
                    return Card(
                      elevation: 0,
                      color: Theme.of(context).brightness == Brightness.dark
                ? Theme.of(context).colorScheme.surfaceContainerHigh
                : Colors.white,
                      margin: const EdgeInsets.only(bottom: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(color: theme.colorScheme.outlineVariant),
                      ),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: color.withValues(alpha: 0.12),
                          child: Icon(icon, color: color, size: 20),
                        ),
                        title: Text(
                          item.title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        subtitle: Text(
                          item.subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: Text(
                          DateFormat('hh:mm a').format(item.timestamp),
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _ViewerMessagesTab extends StatefulWidget {
  final DailyActivityReport report;
  final ViewerClientService client;

  const _ViewerMessagesTab({required this.report, required this.client});

  @override
  State<_ViewerMessagesTab> createState() => _ViewerMessagesTabState();
}

class _ViewerMessagesTabState extends State<_ViewerMessagesTab> {
  String _selectedApp = 'All';
  String _query = '';
  late List<ChatConversation> _allChats;

  @override
  void initState() {
    super.initState();
    _allChats = widget.report.buildConversations();
  }

  @override
  void didUpdateWidget(covariant _ViewerMessagesTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.report != widget.report) {
      _allChats = widget.report.buildConversations();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final apps = <String>{'All', ..._allChats.map((c) => c.appName)}.toList();
    if (!apps.contains(_selectedApp)) _selectedApp = 'All';

    final filtered = _allChats.where((c) {
      if (_selectedApp != 'All' && c.appName != _selectedApp) return false;
      if (_query.isNotEmpty) {
        final q = _query.toLowerCase();
        return c.chatTitle.toLowerCase().contains(q) ||
            c.items.any((i) => i.text.toLowerCase().contains(q));
      }
      return true;
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
          child: TextField(
            decoration: InputDecoration(
              hintText: 'Search contacts, groups, or messages...',
              prefixIcon: const Icon(Icons.search_rounded),
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
        if (apps.length > 1)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
            child: Row(
              children: apps.map((app) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(app),
                    selected: _selectedApp == app,
                    onSelected: (_) => setState(() => _selectedApp = app),
                  ),
                );
              }).toList(),
            ),
          ),
        Expanded(
          child: filtered.isEmpty
              ? const Center(child: Text('No chats logged for this date.'))
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final chat = filtered[index];
                    final lastMsg = chat.items.last;
                    final isDark = theme.brightness == Brightness.dark;
                    return Card(
                      elevation: 0,
                      color: isDark
                          ? theme.colorScheme.surfaceContainerHigh
                          : Colors.white,
                      margin: const EdgeInsets.only(bottom: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(color: theme.colorScheme.outlineVariant),
                      ),
                      child: ListTile(
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => ViewerChatThreadScreen(
                                conversation: chat,
                                client: widget.client,
                              ),
                            ),
                          );
                        },
                        leading: CircleAvatar(
                          radius: 22,
                          backgroundColor: theme.colorScheme.primaryContainer,
                          child: chat.isGroup
                              ? Icon(Icons.group_rounded,
                                  color: theme.colorScheme.primary)
                              : Text(
                                  chat.chatTitle.isNotEmpty
                                      ? chat.chatTitle[0].toUpperCase()
                                      : 'C',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: theme.colorScheme.primary,
                                  ),
                                ),
                        ),
                        title: Row(
                          children: [
                            Expanded(
                              child: Text(
                                chat.chatTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                            Text(
                              DateFormat('hh:mm a').format(chat.lastTimestamp),
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  lastMsg.isSelf
                                      ? 'You: ${lastMsg.text}'
                                      : lastMsg.text,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: lastMsg.isDeleted
                                        ? Colors.red.shade600
                                        : theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.secondaryContainer,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  '${chat.appName} • ${chat.items.length}',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              if (chat.deletedCount > 0) ...[
                                const SizedBox(width: 4),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.red.shade100,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    '${chat.deletedCount} del',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.red.shade900,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _ViewerCallsTab extends StatefulWidget {
  final List<CallLogEntry> calls;
  const _ViewerCallsTab({required this.calls});

  @override
  State<_ViewerCallsTab> createState() => _ViewerCallsTabState();
}

class _ViewerCallsTabState extends State<_ViewerCallsTab> {
  String _sourceFilter = 'All';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (widget.calls.isEmpty) {
      return const Center(child: Text('No calls logged for this date.'));
    }

    final phoneCalls =
        widget.calls.where((c) => c.callSource == 'Phone').toList();
    final whatsappCalls =
        widget.calls.where((c) => c.callSource != 'Phone').toList();
    final filtered = switch (_sourceFilter) {
      'Phone' => phoneCalls,
      'WhatsApp' => whatsappCalls,
      _ => widget.calls,
    };
    final totalSeconds =
        filtered.fold(0, (sum, c) => sum + c.durationSeconds);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              ChoiceChip(
                label: Text('All (${widget.calls.length})'),
                selected: _sourceFilter == 'All',
                onSelected: (_) => setState(() => _sourceFilter = 'All'),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: Text('Phone Calls (${phoneCalls.length})'),
                selected: _sourceFilter == 'Phone',
                onSelected: (_) => setState(() => _sourceFilter = 'Phone'),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: Text('WhatsApp / App (${whatsappCalls.length})'),
                selected: _sourceFilter == 'WhatsApp',
                onSelected: (_) => setState(() => _sourceFilter = 'WhatsApp'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFFCE7F3),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Saved Calls: ${filtered.length}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              Text(
                'Talk Time: ${formatDurationHuman(totalSeconds)}',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: theme.colorScheme.primary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        ...filtered.map((c) {
          final isWhatsApp = c.callSource != 'Phone';
          return Card(
            elevation: 0,
            color: Theme.of(context).brightness == Brightness.dark
                ? Theme.of(context).colorScheme.surfaceContainerHigh
                : Colors.white,
            margin: const EdgeInsets.only(bottom: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: theme.colorScheme.outlineVariant),
            ),
            child: ListTile(
              title: Row(
                children: [
                  Expanded(
                    child: Text(
                      c.contactName,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: isWhatsApp
                          ? Colors.teal.withValues(alpha: 0.14)
                          : Colors.pink.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      c.callSource,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: isWhatsApp
                            ? Colors.teal.shade800
                            : Colors.pink.shade800,
                      ),
                    ),
                  ),
                ],
              ),
              subtitle: Text('${c.number} • ${c.callType}'),
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(DateFormat('hh:mm a').format(c.timestamp),
                      style: const TextStyle(fontSize: 11)),
                  Text(formatDurationShort(c.durationSeconds),
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}

class _ViewerDeletedTab extends StatefulWidget {
  final List<DeletedItemEntry> deletedItems;
  final ViewerClientService client;

  const _ViewerDeletedTab({required this.deletedItems, required this.client});

  @override
  State<_ViewerDeletedTab> createState() => _ViewerDeletedTabState();
}

class _ViewerDeletedTabState extends State<_ViewerDeletedTab> {
  String _filter = 'All';

  @override
  Widget build(BuildContext context) {
    final filtered = switch (_filter) {
      'Messages' => widget.deletedItems
          .where((d) => d.itemType.toLowerCase().contains('message'))
          .toList(),
      'Media' => widget.deletedItems
          .where((d) => d.itemType.toLowerCase().contains('media'))
          .toList(),
      'Chats' => widget.deletedItems
          .where((d) => d.itemType.toLowerCase().contains('chat'))
          .toList(),
      _ => widget.deletedItems,
    };

    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
          child: Row(
            children: ['All', 'Messages', 'Media', 'Chats'].map((f) {
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(f),
                  selected: _filter == f,
                  onSelected: (_) => setState(() => _filter = f),
                ),
              );
            }).toList(),
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? const Center(child: Text('No deleted items for this date.'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final d = filtered[index];
                    final path = d.mediaPath ?? '';
                    final lower = path.toLowerCase();
                    final isImage = path.isNotEmpty &&
                        (lower.endsWith('.jpg') ||
                            lower.endsWith('.jpeg') ||
                            lower.endsWith('.png') ||
                            lower.endsWith('.webp'));

                    return Card(
                      elevation: 0,
                      color: Colors.red.withValues(alpha: 0.04),
                      margin: const EdgeInsets.only(bottom: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                            color: Colors.red.withValues(alpha: 0.25)),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('${d.appName} • ${d.itemType}',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Colors.red)),
                                Text(DateFormat('hh:mm a').format(d.timestamp)),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(d.senderOrChat,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800)),
                            const SizedBox(height: 4),
                            Text(d.content),
                            if (isImage) ...[
                              const SizedBox(height: 10),
                              GestureDetector(
                                onTap: () {
                                  showDialog(
                                    context: context,
                                    builder: (_) => Dialog(
                                      child: Image.network(
                                        widget.client.mediaUrl(path),
                                        headers: widget.client.authHeaders,
                                        fit: BoxFit.contain,
                                      ),
                                    ),
                                  );
                                },
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: Image.network(
                                    widget.client.mediaUrl(path),
                                    headers: widget.client.authHeaders,
                                    height: 180,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                    cacheWidth: 600,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
