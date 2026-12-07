import 'reverb_transport.dart';

/// Fallback WebSocket connector on platforms without `dart:io` (Web uses polling fallback).
Future<ReverbTransport?> connectReverbPlatformSocket(Uri uri) async => null;
