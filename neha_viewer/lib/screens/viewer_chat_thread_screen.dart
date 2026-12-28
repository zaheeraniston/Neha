import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/activity_models.dart';
import '../services/viewer_client_service.dart';

class ViewerChatThreadScreen extends StatelessWidget {
  final ChatConversation conversation;
  final ViewerClientService client;

  const ViewerChatThreadScreen({
    super.key,
    required this.conversation,
    required this.client,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final items = conversation.items;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: theme.colorScheme.primaryContainer,
              child: Icon(
                conversation.isGroup
                    ? Icons.group_rounded
                    : Icons.person_rounded,
                color: theme.colorScheme.primary,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    conversation.chatTitle,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                  Text(
                    '${conversation.appName} • ${items.length} messages'
                    '${conversation.deletedCount > 0 ? ' • ${conversation.deletedCount} deleted' : ''}',
                    style: TextStyle(
                      fontSize: 11,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Container(
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF0E080F) : const Color(0xFFFDF2F8),
        ),
        child: ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          itemCount: items.length,
          itemBuilder: (context, index) {
            final msg = items[index];
            final alignRight = msg.isSelf;

            Color bubbleColor;
            if (msg.isDeleted) {
              bubbleColor = isDark
                  ? const Color(0xFF3F121D)
                  : const Color(0xFFFFE4E6);
            } else if (alignRight) {
              bubbleColor = isDark
                  ? const Color(0xFF6D1B54)
                  : const Color(0xFFFCE7F3);
            } else {
              bubbleColor = isDark ? const Color(0xFF231524) : Colors.white;
            }

            final mediaPath = msg.mediaPath ?? '';
            final lower = mediaPath.toLowerCase();
            final isImage = mediaPath.isNotEmpty &&
                (lower.endsWith('.jpg') ||
                    lower.endsWith('.jpeg') ||
                    lower.endsWith('.png') ||
                    lower.endsWith('.webp'));

            return Align(
              alignment:
                  alignRight ? Alignment.centerRight : Alignment.centerLeft,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.of(context).size.width * 0.78,
                ),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: bubbleColor,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(16),
                      topRight: const Radius.circular(16),
                      bottomLeft: Radius.circular(alignRight ? 16 : 4),
                      bottomRight: Radius.circular(alignRight ? 4 : 16),
                    ),
                    border: Border.all(
                      color: msg.isDeleted
                          ? Colors.red.withValues(alpha: 0.45)
                          : (alignRight
                              ? const Color(0xFFF472B6).withValues(alpha: 0.4)
                              : theme.colorScheme.outlineVariant
                                  .withValues(alpha: 0.5)),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (msg.isDeleted)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.delete_forever_rounded,
                                  size: 13, color: Colors.red.shade700),
                              const SizedBox(width: 4),
                              Text(
                                '${msg.source} (Recovered)',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.red.shade700,
                                ),
                              ),
                            ],
                          ),
                        )
                      else if (!alignRight &&
                          (conversation.isGroup ||
                              msg.sender != conversation.chatTitle))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 3),
                          child: Text(
                            msg.sender,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ),
                      Text(
                        msg.text,
                        style: const TextStyle(fontSize: 14.5, height: 1.32),
                      ),
                      if (isImage) ...[
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.network(
                            client.mediaUrl(mediaPath),
                            headers: client.authHeaders,
                            height: 160,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            cacheWidth: 600,
                          ),
                        ),
                      ],
                      const SizedBox(height: 4),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            DateFormat('hh:mm a').format(msg.timestamp),
                            style: TextStyle(
                              fontSize: 10,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          if (alignRight) ...[
                            const SizedBox(width: 4),
                            Icon(
                              Icons.done_all_rounded,
                              size: 13,
                              color: theme.colorScheme.primary,
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
