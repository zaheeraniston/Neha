import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';

Future<File?> _sessionFile() async {
  try {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/neha_viewer_session.json');
  } catch (_) {
    return null;
  }
}

Future<Map<String, String>?> loadSavedViewerSession() async {
  try {
    final file = await _sessionFile();
    if (file == null || !await file.exists()) return null;
    final map = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
    return map.map((k, v) => MapEntry(k, v.toString()));
  } catch (_) {
    return null;
  }
}

Future<void> saveViewerSession(Map<String, String> session) async {
  try {
    final file = await _sessionFile();
    if (file != null) {
      await file.writeAsString(jsonEncode(session));
    }
  } catch (_) {}
}

Future<void> clearSavedViewerSession() async {
  try {
    final file = await _sessionFile();
    if (file != null && await file.exists()) {
      await file.delete();
    }
  } catch (_) {}
}
