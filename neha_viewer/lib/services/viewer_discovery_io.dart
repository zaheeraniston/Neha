import 'dart:async';
import 'dart:convert';
import 'dart:io';

Future<Map<String, dynamic>?> discoverNehaHostOnLan() async {
  RawDatagramSocket? socket;
  try {
    socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
    socket.broadcastEnabled = true;
    final completer = Completer<Map<String, dynamic>?>();

    socket.listen((event) {
      if (event == RawSocketEvent.read && !completer.isCompleted) {
        final dg = socket?.receive();
        if (dg != null) {
          try {
            final text = utf8.decode(dg.data);
            final json = jsonDecode(text) as Map<String, dynamic>;
            if (json['ip'] != null) {
              completer.complete(json);
            }
          } catch (_) {}
        }
      }
    });

    final payload = utf8.encode('NEHA_DISCOVER');
    socket.send(payload, InternetAddress('255.255.255.255'), 8766);

    return await completer.future.timeout(
      const Duration(seconds: 3),
      onTimeout: () => null,
    );
  } catch (_) {
    return null;
  } finally {
    socket?.close();
  }
}
