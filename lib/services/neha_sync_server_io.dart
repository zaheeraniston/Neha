import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import '../services/activity_service.dart';

class NehaSyncServer extends ChangeNotifier {
  static final NehaSyncServer instance = NehaSyncServer._();
  NehaSyncServer._();

  static const int serverPort = 8765;
  static const int discoveryPort = 8766;

  final Random _rng = Random.secure();
  final Set<String> _validTokens = {};

  HttpServer? _httpServer;
  RawDatagramSocket? _udpSocket;
  Timer? _tickTimer;
  ActivityService? _activityService;
  bool _demoMode = false;

  String currentCode = '';
  int secondsRemaining = 60;
  String localIp = '0.0.0.0';
  int port = serverPort;
  bool isRunning = false;

  int get connectedViewers => _validTokens.length;

  String get qrPayload => jsonEncode({
        'app': 'neha',
        'ip': localIp,
        'port': port,
        'code': currentCode,
      });

  void setDemoMode(bool demo) {
    _demoMode = demo;
  }

  Future<void> start({
    required ActivityService activityService,
    bool demoMode = false,
  }) async {
    _activityService = activityService;
    _demoMode = demoMode;

    if (currentCode.isEmpty) {
      _rotateCode();
    }
    await _loadPersistedTokens();

    _tickTimer ??= Timer.periodic(const Duration(seconds: 1), (_) {
      secondsRemaining--;
      if (secondsRemaining <= 0) {
        _rotateCode();
        secondsRemaining = 60;
      }
      notifyListeners();
    });

    if (isRunning) {
      await _refreshLocalIp();
      notifyListeners();
      return;
    }

    await _refreshLocalIp();

    try {
      _httpServer = await HttpServer.bind(InternetAddress.anyIPv4, serverPort);
      isRunning = true;
      _httpServer!.listen(_handleHttpRequest);
    } catch (_) {
      isRunning = false;
    }

    try {
      _udpSocket = await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        discoveryPort,
        reuseAddress: true,
      );
      _udpSocket!.broadcastEnabled = true;
      _udpSocket!.listen((event) {
        if (event == RawSocketEvent.read) {
          final dg = _udpSocket?.receive();
          if (dg == null) return;
          final msg = utf8.decode(dg.data, allowMalformed: true).trim();
          if (msg == 'NEHA_DISCOVER') {
            final reply = utf8.encode(
              jsonEncode({'ip': localIp, 'port': serverPort}),
            );
            _udpSocket?.send(reply, dg.address, dg.port);
          }
        }
      });
    } catch (_) {}

    notifyListeners();
  }

  Future<void> stop() async {
    _tickTimer?.cancel();
    _tickTimer = null;
    await _httpServer?.close(force: true);
    _httpServer = null;
    _udpSocket?.close();
    _udpSocket = null;
    isRunning = false;
  }

  void _rotateCode() {
    final numCode = 100000 + _rng.nextInt(900000);
    currentCode = numCode.toString();
  }

  Future<void> _refreshLocalIp() async {
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLoopback: false,
      );
      for (final iface in interfaces) {
        for (final addr in iface.addresses) {
          if (!addr.isLoopback && addr.address.contains('.')) {
            localIp = addr.address;
            return;
          }
        }
      }
    } catch (_) {}
  }

  Future<void> _handleHttpRequest(HttpRequest req) async {
    req.response.headers.set('Access-Control-Allow-Origin', '*');
    req.response.headers.set('Content-Type', 'application/json; charset=utf-8');

    try {
      final path = req.uri.path;
      if (path == '/api/pair' && req.method == 'POST') {
        final body = await utf8.decoder.bind(req).join();
        final data = jsonDecode(body) as Map<String, dynamic>;
        final code = (data['code'] ?? '').toString().trim();

        if (code == currentCode) {
          final token = _generateToken();
          _validTokens.add(token);
          await _savePersistedTokens();
          notifyListeners();
          req.response.statusCode = HttpStatus.ok;
          req.response.write(jsonEncode({
            'ok': true,
            'token': token,
            'deviceName': Platform.localHostname,
          }));
        } else {
          req.response.statusCode = HttpStatus.unauthorized;
          req.response.write(jsonEncode({
            'ok': false,
            'error': 'Invalid or expired 6-digit code',
          }));
        }
        await req.response.close();
        return;
      }

      if (path == '/api/disconnect' && req.method == 'POST') {
        final auth = req.headers.value('authorization') ?? '';
        if (auth.startsWith('Bearer ')) {
          final token = auth.substring(7).trim();
          _validTokens.remove(token);
          await _savePersistedTokens();
          notifyListeners();
        }
        req.response.statusCode = HttpStatus.ok;
        req.response.write(jsonEncode({'ok': true}));
        await req.response.close();
        return;
      }

      if (!_isAuthorized(req)) {
        req.response.statusCode = HttpStatus.unauthorized;
        req.response.write(jsonEncode({'error': 'Unauthorized'}));
        await req.response.close();
        return;
      }

      if (path == '/api/report' && req.method == 'GET') {
        final dateStr = req.uri.queryParameters['date'];
        DateTime targetDate = DateTime.now();
        if (dateStr != null && dateStr.isNotEmpty) {
          targetDate = DateTime.tryParse(dateStr) ?? DateTime.now();
        }
        final svc = _activityService ?? ActivityService();
        final report = _demoMode
            ? svc.generateDemoReport(targetDate)
            : await svc.getDailyReport(targetDate);

        req.response.statusCode = HttpStatus.ok;
        req.response.write(jsonEncode(report.toJson()));
        await req.response.close();
        return;
      }

      if (path == '/api/media' && req.method == 'GET') {
        final mediaPath = req.uri.queryParameters['path'] ?? '';
        if (mediaPath.isEmpty || !mediaPath.contains('deleted_media_vault')) {
          req.response.statusCode = HttpStatus.forbidden;
          await req.response.close();
          return;
        }
        final file = File(mediaPath);
        if (!await file.exists()) {
          req.response.statusCode = HttpStatus.notFound;
          await req.response.close();
          return;
        }
        req.response.headers.set('Content-Type', 'application/octet-stream');
        await req.response.addStream(file.openRead());
        await req.response.close();
        return;
      }

      req.response.statusCode = HttpStatus.notFound;
      req.response.write(jsonEncode({'error': 'Not found'}));
      await req.response.close();
    } catch (e) {
      req.response.statusCode = HttpStatus.internalServerError;
      req.response.write(jsonEncode({'error': e.toString()}));
      await req.response.close();
    }
  }

  bool _isAuthorized(HttpRequest req) {
    final auth = req.headers.value('authorization') ?? '';
    if (auth.startsWith('Bearer ')) {
      final token = auth.substring(7).trim();
      if (_validTokens.contains(token)) return true;
    }
    final code = req.headers.value('x-neha-code') ?? '';
    return code.isNotEmpty && code == currentCode;
  }

  String _generateToken() {
    final bytes = List<int>.generate(24, (_) => _rng.nextInt(256));
    return base64UrlEncode(bytes);
  }

  Future<File?> _tokenFile() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      return File('${dir.path}/neha_paired_tokens.json');
    } catch (_) {
      return null;
    }
  }

  Future<void> _loadPersistedTokens() async {
    try {
      final file = await _tokenFile();
      if (file != null && await file.exists()) {
        final list = jsonDecode(await file.readAsString()) as List<dynamic>;
        _validTokens.addAll(list.map((e) => e.toString()));
      }
    } catch (_) {}
  }

  Future<void> _savePersistedTokens() async {
    try {
      final file = await _tokenFile();
      if (file != null) {
        await file.writeAsString(jsonEncode(_validTokens.toList()));
      }
    } catch (_) {}
  }
}
