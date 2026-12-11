import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import '../models/activity_models.dart';
import 'viewer_discovery_stub.dart'
    if (dart.library.io) 'viewer_discovery_io.dart';
import 'viewer_session_stub.dart'
    if (dart.library.io) 'viewer_session_io.dart';

class ViewerClientService {
  static final ViewerClientService instance = ViewerClientService._();
  ViewerClientService._();

  String? _baseUrl;
  String? _token;
  String deviceName = 'Neha Device';

  bool get isConnected => _baseUrl != null && _token != null;
  String? get baseUrl => _baseUrl;
  Map<String, String> get authHeaders =>
      _token != null ? {'Authorization': 'Bearer $_token'} : const {};

  String mediaUrl(String mediaPath) {
    return '$_baseUrl/api/media?path=${Uri.encodeComponent(mediaPath)}';
  }

  Future<bool> restoreSession() async {
    final saved = await loadSavedViewerSession();
    if (saved == null) return false;
    final url = saved['baseUrl'];
    final tok = saved['token'];
    if (url == null || url.isEmpty || tok == null || tok.isEmpty) {
      return false;
    }
    _baseUrl = url;
    _token = tok;
    deviceName = saved['deviceName'] ?? 'Neha Device';
    return true;
  }

  Future<Map<String, dynamic>?> autoDiscoverHost() {
    return discoverNehaHostOnLan();
  }

  Future<void> pairWithCode({
    required String code,
    String? manualIp,
    int port = 8765,
  }) async {
    String? targetIp = manualIp?.trim();
    int targetPort = port;

    if (targetIp == null || targetIp.isEmpty) {
      final found = await autoDiscoverHost();
      if (found == null) {
        throw Exception(
          'Could not auto-find Neha on Wi-Fi. Make sure both phones are on the same Wi-Fi/Hotspot, or scan the QR code / enter Host IP.',
        );
      }
      targetIp = found['ip'].toString();
      targetPort = (found['port'] as num?)?.toInt() ?? 8765;
    }

    final url = 'http://$targetIp:$targetPort';
    final res = await http
        .post(
          Uri.parse('$url/api/pair'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'code': code.trim()}),
        )
        .timeout(const Duration(seconds: 6));

    final body = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode == 200 && body['ok'] == true) {
      _baseUrl = url;
      _token = body['token'].toString();
      deviceName = (body['deviceName'] ?? 'Neha Device').toString();
      await saveViewerSession({
        'baseUrl': _baseUrl!,
        'token': _token!,
        'deviceName': deviceName,
      });
    } else {
      throw Exception(body['error'] ?? 'Invalid or expired 6-digit code');
    }
  }

  Future<void> connectFromQr(String rawQr) async {
    final data = jsonDecode(rawQr) as Map<String, dynamic>;
    final ip = data['ip']?.toString();
    final port = (data['port'] as num?)?.toInt() ?? 8765;
    final code = data['code']?.toString() ?? '';
    if (ip == null || code.isEmpty) {
      throw Exception('Invalid Neha QR code');
    }
    await pairWithCode(code: code, manualIp: ip, port: port);
  }

  Future<DailyActivityReport> fetchReport(DateTime date) async {
    if (!isConnected) {
      throw Exception('Not connected to Neha');
    }
    final dateStr = DateFormat('yyyy-MM-dd').format(date);
    final res = await http
        .get(
          Uri.parse('$_baseUrl/api/report?date=$dateStr'),
          headers: authHeaders,
        )
        .timeout(const Duration(seconds: 8));

    if (res.statusCode != 200) {
      throw Exception('Failed to fetch data (${res.statusCode})');
    }
    final map = jsonDecode(res.body) as Map<String, dynamic>;
    return DailyActivityReport.fromMap(map);
  }

  Future<void> disconnect() async {
    final url = _baseUrl;
    final headers = authHeaders;
    _baseUrl = null;
    _token = null;
    await clearSavedViewerSession();
    if (url != null) {
      try {
        await http
            .post(Uri.parse('$url/api/disconnect'), headers: headers)
            .timeout(const Duration(seconds: 3));
      } catch (_) {}
    }
  }
}
