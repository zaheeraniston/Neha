import 'dart:io';
import 'package:flutter/material.dart';

Widget buildLocalMediaPreview(
  BuildContext context,
  String path, {
  required VoidCallback onOpenFile,
}) {
  final file = File(path);
  if (!file.existsSync()) {
    return const SizedBox.shrink();
  }

  final lower = path.toLowerCase();
  final isImage = lower.endsWith('.jpg') ||
      lower.endsWith('.jpeg') ||
      lower.endsWith('.png') ||
      lower.endsWith('.webp');

  if (isImage) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 10),
        GestureDetector(
          onTap: () {
            showDialog(
              context: context,
              builder: (_) => Dialog(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.file(file, fit: BoxFit.contain),
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                            onPressed: onOpenFile,
                            child: const Text('Open Externally'),
                          ),
                          TextButton(
                            onPressed: () => Navigator.of(context).pop(),
                            child: const Text('Close'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.file(
              file,
              height: 180,
              width: double.infinity,
              fit: BoxFit.cover,
              cacheWidth: 600,
            ),
          ),
        ),
      ],
    );
  }

  return Padding(
    padding: const EdgeInsets.only(top: 10),
    child: OutlinedButton.icon(
      onPressed: onOpenFile,
      icon: const Icon(Icons.play_circle_outline_rounded, size: 18),
      label: const Text('Open / Play Recovered Media'),
    ),
  );
}
