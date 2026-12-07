import 'dart:async';
import 'dart:io' as io;

import 'reverb_transport.dart';

class _IoReverbTransport implements ReverbTransport {
  _IoReverbTransport(this._socket)
    : _stream = _socket.map((event) => event.toString()).asBroadcastStream();

  final io.WebSocket _socket;
  final Stream<String> _stream;

  @override
  Stream<String> get stream => _stream;

  @override
  void send(String data) {
    if (_socket.readyState == io.WebSocket.open) {
      _socket.add(data);
    }
  }

  @override
  Future<void> close() async {
    await _socket.close();
  }
}

/// Connects a `dart:io` WebSocket directly to Laravel Reverb (`:8089`).
Future<ReverbTransport?> connectReverbPlatformSocket(Uri uri) async {
  try {
    final socket = await io.WebSocket.connect(uri.toString()).timeout(
      const Duration(seconds: 6),
    );
    return _IoReverbTransport(socket);
  } catch (_) {
    return null;
  }
}
