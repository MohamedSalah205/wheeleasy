import 'dart:convert';

import 'package:web_socket_channel/status.dart' as status;
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:wheeleasy/ServerConfig.dart';

class WebSocketService {
  late WebSocketChannel channel;
  Function(String, Map<String, dynamic>)? onEventReceived;

  WebSocketService({this.onEventReceived}) {
    connect();
  }

  void connect() {
    channel = WebSocketChannel.connect(
        Uri.parse('ws://${ServerConfig.serverIp}:8080/ws'));

    channel.stream.listen((message) {
      print("Received: $message");
      final Map<String, dynamic> decodedMessage = json.decode(message);
      final String event = decodedMessage["event"] ?? "unknown";

      if (onEventReceived != null) {
        onEventReceived!(event, decodedMessage);
      }
    }, onDone: () {
      print("WebSocket closed");
    }, onError: (error) {
      print("WebSocket error: $error");
    });
  }

  void sendMessage(String event, String content) {
    final message = jsonEncode({
      "event": event,
      "content": content,
    });
    channel.sink.add(message);
  }

  void disconnect() {
    channel.sink.close(status.goingAway);
  }
}
