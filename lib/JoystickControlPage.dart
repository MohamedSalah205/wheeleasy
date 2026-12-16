/*import 'package:flutter/material.dart';
import 'package:flutter_joystick/flutter_joystick.dart';
import 'websocket_service.dart';

class JoystickControlPage extends StatefulWidget {
  @override
  _JoystickControlPageState createState() => _JoystickControlPageState();
}

class _JoystickControlPageState extends State<JoystickControlPage> {
  late WebSocketService _webSocketService;
  String lastMessage = "No command sent";

  @override
  void initState() {
    super.initState();
    _webSocketService = WebSocketService(onEventReceived: _handleEvent);
  }

  void _handleEvent(String event, Map<String, dynamic> data) {
    setState(() {
      lastMessage =
          "Received: ${data['message'] ?? data['content'] ?? 'No message'}";
    });
  }

  void sendCommand(String event, String content) {
    _webSocketService.sendMessage(event, content);
    setState(() {
      lastMessage = "📤 Sent: $event - $content";
    });
  }

  void moveForward() => sendCommand("move_forward", "Chair moving forward");
  void moveBackward() => sendCommand("move_backward", "Chair moving backward");
  void moveLeft() => sendCommand("move_left", "Chair moving left");
  void moveRight() => sendCommand("move_right", "Chair moving right");
  void stopMovement() => sendCommand("stop", "Chair stopped");

  @override
  void dispose() {
    _webSocketService.disconnect();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Joystick Control")),
      body: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            "Use the joystick to control the chair:\n\nUp: Move Forward\nDown: Move Backward\nLeft: Move Left\nRight: Move Right\nRelease: Stop",
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 20),
          Expanded(
            child: Center(
              child: Joystick(
                listener: (details) {
                  if (details.x > 0.5) {
                    moveRight();
                  } else if (details.x < -0.5) {
                    moveLeft();
                  } else if (details.y < -0.5) {
                    moveForward();
                  } else if (details.y > 0.5) {
                    moveBackward();
                  } else {
                    stopMovement(); // Stop when joystick is released (close to center)
                  }
                },
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              lastMessage,
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}
*/