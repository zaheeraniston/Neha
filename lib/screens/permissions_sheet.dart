import 'package:flutter/material.dart';
import '../models/activity_models.dart';
import '../services/activity_service.dart';

class PermissionsSheet extends StatelessWidget {
  final PermissionStatusModel permissions;
  final ActivityService activityService;
  final VoidCallback onRefresh;

  const PermissionsSheet({
    super.key,
    required this.permissions,
    required this.activityService,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: theme.colorScheme.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Icon(Icons.shield_outlined, color: theme.colorScheme.primary),
              const SizedBox(width: 10),
              Text(
                'Device Tracking Permissions',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Neha stores all activity locally on your device. Grant these permissions so screen time, calls, and incoming messages are logged automatically.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 18),
          _PermissionTile(
            icon: Icons.timelapse_rounded,
            title: 'App Usage & Screen Time',
            subtitle: 'Tracks which apps you open and for how many minutes.',
            granted: permissions.usageStats,
            onTap: () async {
              await activityService.openUsageSettings();
            },
          ),
          const SizedBox(height: 10),
          _PermissionTile(
            icon: Icons.mark_chat_unread_outlined,
            title: 'Notification Access (All Notifications)',
            subtitle:
                'Logs every incoming WhatsApp, Messenger, Instagram & SMS notification with time & sender.',
            granted: permissions.notificationListener,
            onTap: () async {
              await activityService.openNotificationSettings();
            },
          ),
          const SizedBox(height: 10),
          _PermissionTile(
            icon: Icons.accessibility_new_rounded,
            title: 'In-App & Sent Message Logger',
            subtitle:
                'Captures inside-app chats & sent messages in WhatsApp, Messenger, Instagram, etc.',
            granted: permissions.accessibility,
            onTap: () async {
              await activityService.openAccessibilitySettings();
            },
          ),
          const SizedBox(height: 10),
          _PermissionTile(
            icon: Icons.call_outlined,
            title: 'Call Logs & Contacts',
            subtitle:
                'Saves incoming, outgoing & missed calls with contact name and duration.',
            granted: permissions.callLog && permissions.contacts,
            onTap: () async {
              await activityService.requestCallAndContactsPermissions();
              onRefresh();
            },
          ),
          const SizedBox(height: 10),
          _PermissionTile(
            icon: Icons.battery_saver_rounded,
            title: 'Unrestricted Background Mode',
            subtitle:
                'Keeps Neha logging 24/7 after install and reboot without being killed by battery saver.',
            granted: permissions.batteryOptimization,
            onTap: () async {
              await activityService.requestIgnoreBatteryOptimization();
            },
          ),
          const SizedBox(height: 10),
          _PermissionTile(
            icon: Icons.folder_copy_outlined,
            title: 'Deleted Media Recovery (All Files)',
            subtitle:
                'Automatically backs up WhatsApp photos, videos & voice notes so deleted media still shows inside Neha.',
            granted: permissions.storageAccess,
            onTap: () async {
              await activityService.openAllFilesSettings();
            },
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () {
                onRefresh();
                Navigator.of(context).pop();
              },
              icon: const Icon(Icons.check_circle_outline),
              label: const Text('Done & Refresh'),
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: Text(
              'Developed by Zaheer • Founder of Neurox Technology',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PermissionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool granted;
  final VoidCallback onTap;

  const _PermissionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.granted,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: granted
            ? Colors.green.withValues(alpha: 0.08)
            : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: granted
              ? Colors.green.withValues(alpha: 0.4)
              : theme.colorScheme.outlineVariant,
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: granted
                ? Colors.green.withValues(alpha: 0.15)
                : theme.colorScheme.primaryContainer,
            child: Icon(
              icon,
              color: granted ? Colors.green.shade700 : theme.colorScheme.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          granted
              ? Chip(
                  label: const Text('Active'),
                  backgroundColor: Colors.green.shade100,
                  labelStyle: TextStyle(
                    color: Colors.green.shade900,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                  side: BorderSide.none,
                  visualDensity: VisualDensity.compact,
                )
              : OutlinedButton(
                  onPressed: onTap,
                  child: const Text('Grant'),
                ),
        ],
      ),
    );
  }
}
