/// Abstract WebSocket transport contract implemented per platform.
abstract class ReverbTransport {
  Stream<String> get stream;
  void send(String data);
  Future<void> close();
}
