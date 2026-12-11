import 'package:flutter/material.dart';

Widget buildLocalMediaPreview(
  BuildContext context,
  String path, {
  required VoidCallback onOpenFile,
}) {
  return OutlinedButton.icon(
    onPressed: onOpenFile,
    icon: const Icon(Icons.perm_media_rounded, size: 16),
    label: const Text('Open Recovered Media'),
  );
}
