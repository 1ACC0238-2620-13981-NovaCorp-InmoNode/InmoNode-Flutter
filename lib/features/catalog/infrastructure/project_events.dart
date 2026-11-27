import 'dart:async';
import 'dart:convert';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:inmonode/core/network/api_constants.dart';

class ProjectEvents {
  final int projectId;
  final void Function() changed;
  WebSocketChannel? channel;
  Timer? heartbeat;
  Timer? reconnect;
  bool closed = false;
  ProjectEvents(this.projectId, this.changed);
  Future<void> connect() async {
    if (closed) return;
    try {
      final uri = Uri.parse('${ApiConstants.baseUrl}/projects/$projectId/events');
      final socket = channel = WebSocketChannel.connect(uri.replace(scheme: uri.scheme == 'https' ? 'wss' : 'ws'));
      await socket.ready;
      if (closed) { await socket.sink.close(); return; }
      heartbeat?.cancel();
      heartbeat = Timer.periodic(const Duration(seconds: 15), (_) => socket.sink.add('ping'));
      socket.stream.listen((value) {
        if (value == 'pong') return;
        try { if ((jsonDecode(value as String) as Map)['type'] == 'LOT_UPDATED') changed(); } on FormatException { /* Ignore malformed events and retain the last catalog snapshot. */ }
      }, onError: (Object _) => retry(), onDone: retry, cancelOnError: true);
    } catch (_) { retry(); }
  }
  void retry() {
    heartbeat?.cancel(); reconnect?.cancel();
    if (!closed) reconnect = Timer(const Duration(seconds: 5), connect);
  }
  void dispose() { closed = true; heartbeat?.cancel(); reconnect?.cancel(); channel?.sink.close(); }
}
