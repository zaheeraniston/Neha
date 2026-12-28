import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import '../models/activity_models.dart';
import 'supabase_config.dart';
import 'viewer_discovery_stub.dart'
    if (dart.library.io) 'viewer_discovery_io.dart';
import 'viewer_session_stub.dart'
    if (dart.library.io) 'viewer_session_io.dart';

class ViewerClientService {
  static final ViewerClientService instance = ViewerClientService._();
  ViewerClientService._();

  String _mode = 'cloud'; // 'cloud' or 'lan'
  String? _deviceId;
  String? _baseUrl;
  String? _token;
  String deviceName = 'Neha Device';

  bool get isCloudMode => _mode == 'cloud';
  bool get isConnected =>
      _token != null &&
      ((_mode == 'cloud' && _deviceId != null) ||
          (_mode == 'lan' && _baseUrl != null));

  String? get baseUrl => _baseUrl;
  Map<String, String> get authHeaders =>
      (_mode == 'lan' && _token != null)
          ? {'Authorization': 'Bearer $_token'}
          : const {};

  String mediaUrl(String mediaPath) {
    if (mediaPath.startsWith('http://') || mediaPath.startsWith('https://')) {
      return mediaPath;
    }
    return '$_baseUrl/api/media?path=${Uri.encodeComponent(mediaPath)}';
  }

  Future<bool> restoreSession() async {
    final saved = await loadSavedViewerSession();
    if (saved == null) return false;
    final mode = saved['mode'] ?? 'lan';
    final tok = saved['token'];
    if (tok == null || tok.isEmpty) return false;

    if (mode == 'cloud') {
      final devId = saved['deviceId'];
      if (devId == null || devId.isEmpty) return false;
      _mode = 'cloud';
      _deviceId = devId;
      _token = tok;
      deviceName = saved['deviceName'] ?? 'Neha Device';
      return true;
    } else {
      final url = saved['baseUrl'];
      if (url == null || url.isEmpty) return false;
      _mode = 'lan';
      _baseUrl = url;
      _token = tok;
      deviceName = saved['deviceName'] ?? 'Neha Device';
      return true;
    }
  }

  Future<Map<String, dynamic>?> autoDiscoverHost() {
    return discoverNehaHostOnLan();
  }

  Future<void> pairWithCode({
    required String code,
    String? manualIp,
    int port = 8765,
    String? deviceId,
  }) async {
    final trimmedIp = manualIp?.trim();
    if (trimmedIp != null && trimmedIp.isNotEmpty) {
      await _pairViaLan(code: code, ip: trimmedIp, port: port);
      return;
    }

    // Primary: Pair via Supabase Cloud (works on 4G/5G, any Wi-Fi, anywhere)
    try {
      final res = await http
          .post(
            Uri.parse('${SupabaseConfig.url}/rest/v1/rpc/pair_neha_viewer'),
            headers: SupabaseConfig.headers,
            body: jsonEncode({
              'p_code': code.trim(),
              'p_device_id': deviceId,
            }),
          )
          .timeout(const Duration(seconds: 10));

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        if (data['ok'] == true) {
          _mode = 'cloud';
          _deviceId = data['device_id'].toString();
          _token = data['token'].toString();
          deviceName = (data['device_name'] ?? 'Neha Device').toString();
          await saveViewerSession({
            'mode': 'cloud',
            'deviceId': _deviceId!,
            'token': _token!,
            'deviceName': deviceName,
          });
          return;
        }
        throw Exception(data['error'] ?? 'Invalid or expired 6-digit code');
      } else {
        throw Exception('Cloud pairing error (${res.statusCode}): ${res.body}');
      }
    } catch (e) {
      // Only fall back to LAN discovery if cloud was unreachable (not for invalid code)
      final msg = e.toString();
      if (!msg.contains('Invalid or expired') && !msg.contains('Cloud pairing error')) {
        final found = await autoDiscoverHost();
        if (found != null) {
          await _pairViaLan(
            code: code,
            ip: found['ip'].toString(),
            port: (found['port'] as num?)?.toInt() ?? 8765,
          );
          return;
        }
      }
      rethrow;
    }
  }

  Future<void> _pairViaLan({
    required String code,
    required String ip,
    required int port,
  }) async {
    final url = 'http://$ip:$port';
    final res = await http
        .post(
          Uri.parse('$url/api/pair'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'code': code.trim()}),
        )
        .timeout(const Duration(seconds: 6));

    final body = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode == 200 && body['ok'] == true) {
      _mode = 'lan';
      _baseUrl = url;
      _token = body['token'].toString();
      deviceName = (body['deviceName'] ?? 'Neha Device').toString();
      await saveViewerSession({
        'mode': 'lan',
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
    final deviceId = data['deviceId']?.toString();
    final ip = data['ip']?.toString();
    final port = (data['port'] as num?)?.toInt() ?? 8765;
    final code = data['code']?.toString() ?? '';
    if (code.isEmpty) {
      throw Exception('Invalid Neha QR code');
    }

    if (deviceId != null && deviceId.isNotEmpty) {
      await pairWithCode(code: code, deviceId: deviceId);
      return;
    }
    if (ip != null && ip.isNotEmpty) {
      await pairWithCode(code: code, manualIp: ip, port: port);
      return;
    }
    await pairWithCode(code: code);
  }

  Future<DailyActivityReport> fetchReport(DateTime date) async {
    if (!isConnected) {
      throw Exception('Not connected to Neha');
    }
    final dateStr = DateFormat('yyyy-MM-dd').format(date);

    if (_mode == 'cloud') {
      final res = await http
          .get(
            Uri.parse(
                '${SupabaseConfig.url}/rest/v1/neha_daily_reports?device_id=eq.$_deviceId&date_str=eq.$dateStr&select=report_json'),
            headers: SupabaseConfig.headers,
          )
          .timeout(const Duration(seconds: 10));

      if (res.statusCode != 200) {
        throw Exception('Cloud sync error (${res.statusCode})');
      }
      final rows = jsonDecode(res.body) as List<dynamic>;
      if (rows.isEmpty) {
        return DailyActivityReport(
          dateStr: dateStr,
          totalScreenTimeSeconds: 0,
          appSummaries: const [],
          appSessions: const [],
          callLogs: const [],
          messageLogs: const [],
        );
      }
      final reportJson = rows.first['report_json'] as Map<String, dynamic>;
      return DailyActivityReport.fromMap(reportJson);
    }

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
    final mode = _mode;
    final devId = _deviceId;
    final url = _baseUrl;
    final tok = _token;
    final headers = authHeaders;

    _deviceId = null;
    _baseUrl = null;
    _token = null;
    await clearSavedViewerSession();

    if (mode == 'cloud' && devId != null && tok != null) {
      try {
        await http
            .post(
              Uri.parse(
                  '${SupabaseConfig.url}/rest/v1/rpc/disconnect_neha_viewer'),
              headers: SupabaseConfig.headers,
              body: jsonEncode({'p_device_id': devId, 'p_token': tok}),
            )
            .timeout(const Duration(seconds: 4));
      } catch (_) {}
    } else if (url != null) {
      try {
        await http
            .post(Uri.parse('$url/api/disconnect'), headers: headers)
            .timeout(const Duration(seconds: 3));
      } catch (_) {}
    }
  }
}
