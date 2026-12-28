import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../services/neha_sync_server.dart';

class ConnectViewerSheet extends StatefulWidget {
  const ConnectViewerSheet({super.key});

  @override
  State<ConnectViewerSheet> createState() => _ConnectViewerSheetState();
}

class _ConnectViewerSheetState extends State<ConnectViewerSheet> {
  @override
  void initState() {
    super.initState();
    NehaSyncServer.instance.ensureCloudReady();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final server = NehaSyncServer.instance;

    return ListenableBuilder(
      listenable: server,
      builder: (context, _) {
        final digits = server.currentCode.padRight(6, '0').split('');
        final progress = (server.secondsRemaining / 60.0).clamp(0.0, 1.0);
        final isReady = server.deviceId.isNotEmpty;

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Icon(Icons.qr_code_2_rounded, color: theme.colorScheme.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Connect Neha Viewer',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: server.cloudSynced
                          ? Colors.green.withValues(alpha: 0.14)
                          : Colors.orange.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      server.cloudSynced ? 'Cloud Ready' : 'Syncing...',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: server.cloudSynced
                            ? Colors.green.shade800
                            : Colors.orange.shade800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Open Neha Viewer on any device (4G/5G or any Wi-Fi anywhere) and scan this QR code or enter the 6-digit code.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: const Color(0xFFF9A8D4),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFEC4899).withValues(alpha: 0.12),
                      blurRadius: 16,
                    ),
                  ],
                ),
                child: isReady
                    ? QrImageView(
                        data: server.qrPayload,
                        version: QrVersions.auto,
                        size: 195,
                        backgroundColor: Colors.white,
                      )
                    : const SizedBox(
                        width: 195,
                        height: 195,
                        child: Center(child: CircularProgressIndicator()),
                      ),
              ),
              const SizedBox(height: 18),
              Text(
                'OR ENTER 6-DIGIT PAIRING CODE',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: digits
                    .map(
                      (d) => Container(
                        width: 42,
                        height: 50,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFCE7F3),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFEC4899)),
                        ),
                        child: Text(
                          d,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF9D174D),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 6,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Refreshes in ${server.secondsRemaining}s',
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest
                      .withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      server.cloudSynced
                          ? 'Cloud Sync: Active (Any Network)'
                          : 'LAN: ${server.localIp}:${server.port}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'Connected: ${server.connectedViewers}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: server.connectedViewers > 0
                            ? Colors.green.shade700
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
