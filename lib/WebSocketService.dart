/* import 'dart:convert';
import 'package:web_socket_channel/status.dart' as status;
import 'package:web_socket_channel/web_socket_channel.dart';

class WebSocketService {
  late WebSocketChannel channel;
  Function(String, Map<String, dynamic>)? onEventReceived;

  WebSocketService({this.onEventReceived}) {
    connect();
  }

  void connect() {
    try {
      channel =
          WebSocketChannel.connect(Uri.parse('ws://192.168.1.15:8080/ws'));
      print("✅ WebSocket connected!");

      channel.stream.listen((message) {
        print("📩 Received: $message");
        try {
          final Map<String, dynamic> decodedMessage = json.decode(message);
          final String event = decodedMessage["event"] ?? "unknown";

          if (onEventReceived != null) {
            onEventReceived!(event, decodedMessage);
          }
        } catch (e) {
          print("❌ Error decoding JSON: $e");
        }
      }, onDone: () {
        print("⚠️ WebSocket closed! Reconnecting...");
        reconnect();
      }, onError: (error) {
        print("❌ WebSocket error: $error");
        reconnect();
      });
    } catch (e) {
      print("❌ Connection failed: $e");
    }
  }

  void reconnect() {
    Future.delayed(Duration(seconds: 5), () {
      print("🔄 Reconnecting...");
      connect();
    });
  }

  Future<String> sendEvent(String event, String content) async {
    final message = jsonEncode({"event": event, "content": content});
    try {
      print("📤 Sending: $message");
      channel.sink.add(message);
      return message; // Return the sent JSON string
    } catch (e) {
      print("❌ Failed to send: $e");
      return "Error: $e";
    }
  }

  void disconnect() {
    channel.sink.close(status.goingAway);
  }
}*/
