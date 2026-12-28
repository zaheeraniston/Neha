import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../main.dart';
import '../models/activity_models.dart';
import '../services/activity_service.dart';
import '../services/neha_sync_server.dart';
import '../widgets/local_media_preview_stub.dart'
    if (dart.library.io) '../widgets/local_media_preview_io.dart';
import 'chat_thread_screen.dart';
import 'connect_viewer_sheet.dart';
import 'pdf_export_tab.dart';
import 'permissions_sheet.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  final ActivityService _service = ActivityService();

  int _currentTab = 0;
  int _loadToken = 0;
  DateTime _selectedDate = DateTime.now();
  bool _loading = true;
  bool _demoMode = kIsWeb;

  PermissionStatusModel _permissions = const PermissionStatusModel(
    usageStats: false,
    notificationListener: false,
    accessibility: false,
    callLog: false,
    contacts: false,
    batteryOptimization: false,
  );

  late DailyActivityReport _report;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _report = DailyActivityReport(
      dateStr: DateFormat('yyyy-MM-dd').format(_selectedDate),
      totalScreenTimeSeconds: 0,
      appSummaries: const [],
      appSessions: const [],
      callLogs: const [],
      messageLogs: const [],
    );
    _loadData();
    NehaSyncServer.instance.start(
      activityService: _service,
      demoMode: _demoMode,
    );
  }

  @override
  void dispose() {
    NehaSyncServer.instance.stop();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadData();
    }
  }

  Future<void> _loadData() async {
    final token = ++_loadToken;
    setState(() => _loading = true);
    final perms = await _service.checkPermissions();

    DailyActivityReport report;
    if (_demoMode) {
      report = _service.generateDemoReport(_selectedDate);
    } else {
      try {
        report = await _service.getDailyReport(_selectedDate);
      } catch (_) {
        report = DailyActivityReport(
          dateStr: DateFormat('yyyy-MM-dd').format(_selectedDate),
          totalScreenTimeSeconds: 0,
          appSummaries: const [],
          appSessions: const [],
          callLogs: const [],
          messageLogs: const [],
        );
      }
    }

    if (!mounted || token != _loadToken) return;
    setState(() {
      _permissions = perms;
      _report = report;
      _loading = false;
    });
    NehaSyncServer.instance.syncLoadedReport(report, _selectedDate);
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
      _loadData();
    }
  }

  void _shiftDate(int deltaDays) {
    final next = _selectedDate.add(Duration(days: deltaDays));
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    final nextDate = DateTime(next.year, next.month, next.day);
    if (nextDate.isAfter(todayDate)) return;
    setState(() => _selectedDate = next);
    _loadData();
    NehaSyncServer.instance.start(
      activityService: _service,
      demoMode: _demoMode,
    );
  }

  void _openConnectViewerSheet() {
    NehaSyncServer.instance.setDemoMode(_demoMode);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const ConnectViewerSheet(),
    );
  }

  void _openPermissionsSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => PermissionsSheet(
        permissions: _permissions,
        activityService: _service,
        onRefresh: _loadData,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final today = DateTime.now();
    final isToday = DateUtils.isSameDay(_selectedDate, today);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.asset(
                'assets/icon/neha_logo.png',
                width: 34,
                height: 34,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 10),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Neha',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 19),
                ),
                Text(
                  'by Zaheer • Neurox Technology',
                  style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ],
        ),
        actions: [
          ListenableBuilder(
            listenable: NehaSyncServer.instance,
            builder: (context, _) {
              final connected = NehaSyncServer.instance.connectedViewers > 0;
              return IconButton(
                tooltip: connected
                    ? 'Viewer Connected (${NehaSyncServer.instance.connectedViewers})'
                    : 'Connect Neha Viewer (Not Connected)',
                onPressed: _openConnectViewerSheet,
                icon: Badge(
                  isLabelVisible: connected,
                  backgroundColor: Colors.green,
                  label: Text('${NehaSyncServer.instance.connectedViewers}'),
                  child: Icon(
                    Icons.qr_code_2_rounded,
                    color: connected ? Colors.green.shade700 : null,
                  ),
                ),
              );
            },
          ),
          IconButton(
            tooltip: Theme.of(context).brightness == Brightness.dark
                ? 'Switch to Light Mode'
                : 'Switch to Dark Mode',
            onPressed: () {
              nehaThemeMode.value =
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
          Tooltip(
            message: _demoMode ? 'Switch to Live Device Data' : 'Preview Demo Data',
            child: IconButton(
              onPressed: () {
                setState(() => _demoMode = !_demoMode);
                NehaSyncServer.instance.setDemoMode(_demoMode);
                _loadData();
              },
              icon: Icon(
                _demoMode ? Icons.science_rounded : Icons.science_outlined,
                color: _demoMode ? theme.colorScheme.primary : null,
              ),
            ),
          ),
          IconButton(
            tooltip:
                'Permissions (${_permissions.grantedCount}/${PermissionStatusModel.totalPermissions})',
            onPressed: _openPermissionsSheet,
            icon: Badge(
              isLabelVisible: !_permissions.allGranted,
              label: Text(
                '${PermissionStatusModel.totalPermissions - _permissions.grantedCount}',
              ),
              child: Icon(
                _permissions.allGranted
                    ? Icons.verified_user_rounded
                    : Icons.shield_outlined,
                color: _permissions.allGranted ? Colors.green : Colors.orange,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loadData,
            icon: const Icon(Icons.refresh_rounded),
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
                                : DateFormat('EEE, dd MMM yyyy').format(_selectedDate),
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
          : Column(
              children: [
                if (_demoMode)
                  Container(
                    width: double.infinity,
                    color: theme.colorScheme.primaryContainer,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    child: Row(
                      children: [
                        Icon(
                          Icons.info_outline,
                          size: 16,
                          color: theme.colorScheme.onPrimaryContainer,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Demo Preview Mode active — showing sample activity data.',
                            style: TextStyle(
                              fontSize: 12,
                              color: theme.colorScheme.onPrimaryContainer,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            setState(() => _demoMode = false);
                            _loadData();
                          },
                          child: const Text('Use Live'),
                        ),
                      ],
                    ),
                  ),
                Expanded(
                  child: switch (_currentTab) {
                    0 => _DashboardTab(
                        report: _report,
                        permissions: _permissions,
                        onOpenPermissions: _openPermissionsSheet,
                        onExportPdf: () => setState(() => _currentTab = 5),
                      ),
                    1 => _TimelineTab(report: _report),
                    2 => _MessagesTab(report: _report),
                    3 => _CallsTab(calls: _report.callLogs),
                    4 => _DeletedTab(deletedItems: _report.deletedItems),
                    _ => PdfExportTab(
                        report: _report,
                        selectedDate: _selectedDate,
                        onPickDate: _pickDate,
                      ),
                  },
                ),
              ],
            ),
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

class _DashboardTab extends StatelessWidget {
  final DailyActivityReport report;
  final PermissionStatusModel permissions;
  final VoidCallback onOpenPermissions;
  final VoidCallback onExportPdf;

  const _DashboardTab({
    required this.report,
    required this.permissions,
    required this.onOpenPermissions,
    required this.onExportPdf,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final totalSec = report.totalScreenTimeSeconds;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (!permissions.allGranted)
          Card(
            color: Colors.amber.shade50,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: Colors.amber.shade300),
            ),
            child: ListTile(
              leading: Icon(Icons.warning_amber_rounded, color: Colors.amber.shade800),
              title: const Text(
                'Enable Permissions for Full Tracking',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              subtitle: Text(
                '${permissions.grantedCount}/${PermissionStatusModel.totalPermissions} permissions active. Tap to enable full 24/7 tracking.',
                style: const TextStyle(fontSize: 12),
              ),
              trailing: FilledButton.tonal(
                onPressed: onOpenPermissions,
                child: const Text('Setup'),
              ),
            ),
          ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                Color(0xFFEC4899),
                Color(0xFFBE185D),
                Color(0xFF7C3AED),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFEC4899).withValues(alpha: 0.30),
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
                      foregroundColor: theme.colorScheme.primary,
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
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _HeroStatPill(
                    icon: Icons.apps_rounded,
                    label: '${report.appSummaries.length} Apps',
                  ),
                  _HeroStatPill(
                    icon: Icons.chat_rounded,
                    label: '${report.messageLogs.length} Msgs',
                  ),
                  _HeroStatPill(
                    icon: Icons.call_rounded,
                    label: '${report.callLogs.length} Calls',
                  ),
                  _HeroStatPill(
                    icon: Icons.delete_sweep_rounded,
                    label: '${report.deletedItems.length} Deleted',
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'App Usage Breakdown',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              '${report.appSummaries.length} apps',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (report.appSummaries.isEmpty)
          _EmptyStateCard(
            icon: Icons.hourglass_empty_rounded,
            title: 'No app usage recorded yet',
            subtitle:
                'Grant Usage Access permission or toggle Demo Mode (flask icon) to preview.',
          )
        else
          ...report.appSummaries.asMap().entries.map((entry) {
            final idx = entry.key;
            final app = entry.value;
            const palette = [
              Color(0xFFEC4899),
              Color(0xFF8B5CF6),
              Color(0xFF0D9488),
              Color(0xFFF59E0B),
              Color(0xFF0EA5E9),
              Color(0xFFF43F5E),
            ];
            final appColor = palette[idx % palette.length];
            final pct = totalSec > 0
                ? (app.totalDurationSeconds / totalSec).clamp(0.0, 1.0)
                : 0.0;
            return Card(
              elevation: 0,
              color: theme.brightness == Brightness.dark
                  ? theme.colorScheme.surfaceContainerHigh
                  : Colors.white,
              margin: const EdgeInsets.only(bottom: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: appColor.withValues(alpha: 0.28)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 19,
                          backgroundColor: appColor.withValues(alpha: 0.14),
                          child: Text(
                            app.appName.isNotEmpty
                                ? app.appName[0].toUpperCase()
                                : 'A',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: appColor,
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
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          formatDurationShort(app.totalDurationSeconds),
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: appColor,
                            fontSize: 15,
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
                        backgroundColor: appColor.withValues(alpha: 0.12),
                        valueColor: AlwaysStoppedAnimation<Color>(appColor),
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

class _HeroStatPill extends StatelessWidget {
  final IconData icon;
  final String label;

  const _HeroStatPill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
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

class _TimelineTab extends StatefulWidget {
  final DailyActivityReport report;

  const _TimelineTab({required this.report});

  @override
  State<_TimelineTab> createState() => _TimelineTabState();
}

class _TimelineTabState extends State<_TimelineTab> {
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
  void didUpdateWidget(covariant _TimelineTab oldWidget) {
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
              ? const _EmptyStateCard(
                  icon: Icons.history_toggle_off_rounded,
                  title: 'No timeline events',
                  subtitle: 'Activity events for this date will appear here.',
                )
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
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              DateFormat('hh:mm a').format(item.timestamp),
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                item.badge,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: color,
                                ),
                              ),
                            ),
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

class _MessagesTab extends StatefulWidget {
  final DailyActivityReport report;

  const _MessagesTab({required this.report});

  @override
  State<_MessagesTab> createState() => _MessagesTabState();
}

class _MessagesTabState extends State<_MessagesTab> {
  String _selectedApp = 'All';
  String _query = '';
  late List<ChatConversation> _allChats;

  @override
  void initState() {
    super.initState();
    _allChats = widget.report.buildConversations();
  }

  @override
  void didUpdateWidget(covariant _MessagesTab oldWidget) {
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
              ? const _EmptyStateCard(
                  icon: Icons.mark_chat_unread_outlined,
                  title: 'No chats logged',
                  subtitle:
                      'WhatsApp, Messenger, Instagram & SMS chats (including replies & deleted messages) will appear grouped here.',
                )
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
                              builder: (_) =>
                                  ChatThreadScreen(conversation: chat),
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

class _CallsTab extends StatefulWidget {
  final List<CallLogEntry> calls;

  const _CallsTab({required this.calls});

  @override
  State<_CallsTab> createState() => _CallsTabState();
}

class _CallsTabState extends State<_CallsTab> {
  String _sourceFilter = 'All';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (widget.calls.isEmpty) {
      return const _EmptyStateCard(
        icon: Icons.call_outlined,
        title: 'No call logs for this date',
        subtitle:
            'Phone calls and WhatsApp voice/video calls with exact duration are saved permanently here.',
      );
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
            color: theme.colorScheme.primaryContainer.withValues(alpha: 0.45),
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
          final (icon, color) = switch (c.callType) {
            'Incoming' || 'Incoming Voice' || 'Incoming Video' => (
                Icons.call_received_rounded,
                Colors.green
              ),
            'Outgoing' || 'Outgoing Voice' || 'Outgoing Video' => (
                Icons.call_made_rounded,
                Colors.blue
              ),
            'Missed' || 'Missed Voice' || 'Missed Video' => (
                Icons.call_missed_rounded,
                Colors.red
              ),
            _ => (Icons.call_rounded, isWhatsApp ? Colors.teal : Colors.orange),
          };
          return Card(
            elevation: 0,
            margin: const EdgeInsets.only(bottom: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: theme.colorScheme.outlineVariant),
            ),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: color.withValues(alpha: 0.12),
                child: Icon(icon, color: color),
              ),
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
                          : Colors.indigo.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      c.callSource,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: isWhatsApp
                            ? Colors.teal.shade800
                            : Colors.indigo.shade800,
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
                  Text(
                    DateFormat('hh:mm a').format(c.timestamp),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    formatDurationShort(c.durationSeconds),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: color,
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

class _DeletedTab extends StatefulWidget {
  final List<DeletedItemEntry> deletedItems;

  const _DeletedTab({required this.deletedItems});

  @override
  State<_DeletedTab> createState() => _DeletedTabState();
}

class _DeletedTabState extends State<_DeletedTab> {
  String _filter = 'All';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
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
              ? const _EmptyStateCard(
                  icon: Icons.delete_sweep_outlined,
                  title: 'No deleted items logged',
                  subtitle:
                      'Deleted WhatsApp messages, deleted media, and deleted/cleared chats will be recovered & shown here.',
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final d = filtered[index];
                    return Card(
                      elevation: 0,
                      margin: const EdgeInsets.only(bottom: 10),
                      color: Colors.red.withValues(alpha: 0.04),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                          color: Colors.red.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.red.shade100,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        d.itemType,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.red.shade900,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      d.appName,
                                      style: theme.textTheme.labelMedium
                                          ?.copyWith(fontWeight: FontWeight.w700),
                                    ),
                                  ],
                                ),
                                Text(
                                  DateFormat('hh:mm a').format(d.timestamp),
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              d.senderOrChat,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              d.content,
                              style: theme.textTheme.bodyMedium,
                            ),
                            if (d.mediaPath != null && d.mediaPath!.isNotEmpty)
                              buildLocalMediaPreview(
                                context,
                                d.mediaPath!,
                                onOpenFile: () {
                                  ActivityService().openLocalFile(d.mediaPath!);
                                },
                              ),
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

class _EmptyStateCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _EmptyStateCard({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 52, color: theme.colorScheme.outline),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
