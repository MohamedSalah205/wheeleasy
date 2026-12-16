import 'dart:async';

import 'package:flutter/material.dart';
import 'package:web_socket_channel/status.dart' as status;
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:wheeleasy/HomePage.dart';
import 'package:wheeleasy/LiveCameraPage.dart';
import 'package:wheeleasy/NotificationsPage.dart';
import 'package:wheeleasy/ServerConfig.dart';
import 'package:wheeleasy/sensor_data_screen.dart';
import 'package:flutter_joystick/flutter_joystick.dart';
import 'websocket_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class HomeScreen extends StatefulWidget {
  final int? initialIndex;
  const HomeScreen({super.key, this.initialIndex});

  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  String _selectedMode = "Joystick";
  late List<Widget> _widgetOptions;
  
  int _unreadNotifications = 0;
  Timer? _notificationTimer;
  WebSocketChannel? _channel;

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialIndex ?? 0;
    _widgetOptions = _initializeWidgetOptions();
    _loadSavedMode();
    _startNotificationListener();
    _connectToWebSocket(); // NEW: Connect to WebSocket
  }

  @override
  void dispose() {
    _notificationTimer?.cancel();
    _channel?.sink.close(status.normalClosure); // Close WebSocket connection
    super.dispose();
  }

  void _startNotificationListener() {
    _checkForNewNotifications();
    _notificationTimer = Timer.periodic(const Duration(seconds: 2), (timer) {
      _checkForNewNotifications();
    });
  }

  void _connectToWebSocket() {
    final url = 'ws://${ServerConfig.serverIp}:5000/alerts';
    try {
      _channel = WebSocketChannel.connect(Uri.parse(url));

      _channel!.stream.listen((message) {
        // Assume the server sends a simple JSON like {"new_alert": true}
        try {
          final data = jsonDecode(message);
          if ((data['new_alert'] == true || data['type'] == 'alert') &&
              data.containsKey('message') &&
              data.containsKey('time')) {
            _saveNewAlert(data['message'], data['time']);
          }
        } catch (e) {
          debugPrint('Error parsing WebSocket message: $e');
        }
      }, onError: (error) {
        debugPrint('WebSocket error: $error');
      }, onDone: () {
        debugPrint('WebSocket connection closed');
      });
    } catch (e) {
      debugPrint('Failed to connect WebSocket: $e');
    }
  }

  Future<void> _updateNotificationCount() async {
    final prefs = await SharedPreferences.getInstance();
    final alerts = prefs.getStringList('alerts') ?? [];
    final unreadCount = prefs.getInt('unread_count') ??
        alerts.where((alert) {
          try {
            final decoded = jsonDecode(alert);
            return decoded['isRead'] == false;
          } catch (e) {
            return true;
          }
        }).length;

    if (mounted) {
      setState(() {
        _unreadNotifications = unreadCount;
      });
    }
  }

  Future<void> _checkForNewNotifications() async {
    final prefs = await SharedPreferences.getInstance();
    final alerts = prefs.getStringList('alerts') ?? [];
    final unreadCount = prefs.getInt('unread_count') ??
        alerts.where((alert) {
          try {
            final decoded = jsonDecode(alert);
            return decoded['isRead'] == false;
          } catch (e) {
            return true;
          }
        }).length;

    if (mounted) {
      setState(() {
        _unreadNotifications = unreadCount;
      });
    }
  }

  Future<void> _loadSavedMode() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _selectedMode = prefs.getString('selected_mode') ?? "Joystick";
      _widgetOptions = _initializeWidgetOptions();
    });
  }

  Future<void> _saveMode(String mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('selected_mode', mode);
    if (mounted) {
      setState(() {
        _selectedMode = mode;
        _widgetOptions = _initializeWidgetOptions();
        if (mode == "App") {
          _selectedIndex = 2;
        }
      });
    }
  }

  Future<void> _saveNewAlert(String message, String time) async {
    final prefs = await SharedPreferences.getInstance();
    final alerts = prefs.getStringList('alerts') ?? [];

    final newAlert = {
      'message': message,
      'time': time,
      'isRead': false,
    };

    final encodedAlert = jsonEncode(newAlert);

    // Prevent duplicates
    if (!alerts.contains(encodedAlert)) {
      alerts.insert(0, encodedAlert); // newest first
      await prefs.setStringList('alerts', alerts);
      await prefs.setInt(
          'unread_count',
          alerts.where((alert) {
            try {
              final decoded = jsonDecode(alert);
              return decoded['isRead'] == false;
            } catch (_) {
              return false;
            }
          }).length);

      if (mounted) {
        setState(() {
          _unreadNotifications++;
        });
      }
    }
  }

  List<Widget> _initializeWidgetOptions() {
    return [
      HomePage(
        selectedMode: _selectedMode,
        onModeChange: _saveMode,
      ),
      SensorDataScreen(),
      JoystickControlPage(),
      const ChatBotPage(),
    ];
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Wheel Control App'),
        backgroundColor: const Color.fromARGB(195, 202, 196, 196),
        actions: [
          // Notifications Icon with badge
          Stack(
            clipBehavior: Clip.none,
            children: [
              IconButton(
                icon: const Icon(Icons.notifications),
                style: ButtonStyle(
                  iconColor: WidgetStateProperty.all(Colors.black),
                  iconSize: WidgetStateProperty.all(40),
                ),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => AlertsPage(
                        onNotificationsRead: () {
                          _updateNotificationCount();
                        },
                        onNotificationsClear: () {
                          _updateNotificationCount();
                        },
                      ),
                    ),
                  ).then((_) {
                    _updateNotificationCount();
                  });
                },
                tooltip: 'Notifications',
              ),
              if (_unreadNotifications > 0)
                Positioned(
                  right: 5,
                  top: 5,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 20,
                      minHeight: 20,
                    ),
                    child: Text(
                      _unreadNotifications > 9 ? '9+' : '$_unreadNotifications',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
          // Live Camera
          IconButton(
            icon: const Icon(Icons.videocam),
            style: ButtonStyle(
              iconColor: WidgetStateProperty.all(Colors.red),
              iconSize: WidgetStateProperty.all(40),
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => LiveCameraPage()),
              );
            },
            tooltip: 'Live Camera',
          ),
        ],
      ),
      body: _widgetOptions.isNotEmpty
          ? _widgetOptions[_selectedIndex]
          : const Center(child: CircularProgressIndicator()),
      bottomNavigationBar: BottomNavigationBar(
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(
              icon: Icon(Icons.bar_chart), label: 'Sensor Data'),
          BottomNavigationBarItem(
              icon: Icon(Icons.settings), label: 'Controls'),
          BottomNavigationBarItem(icon: Icon(Icons.chat), label: 'Chat Bot'),
        ],
        currentIndex: _selectedIndex,
        selectedItemColor: const Color.fromARGB(255, 76, 130, 175),
        unselectedItemColor: Colors.black,
        showUnselectedLabels: true,
        onTap: _onItemTapped,
      ),
    );
  }
}

class ChatBotPage extends StatefulWidget {
  const ChatBotPage({super.key});

  @override
  _ChatBotPageState createState() => _ChatBotPageState();
}

class _ChatBotPageState extends State<ChatBotPage> {
  final TextEditingController _controller = TextEditingController();
  List<Map<String, String>> messages = [];
  List<String> chatTitles = [];
  String currentChatTitle = "New Chat"; // Default title
  bool isNewChat = true; // To track if it's a new chat

  final String apiKey =
      "AIzaSyAuy4zvxaoQcRduMoBSoObkJWbaM6seIyY"; // Replace with your API key

  @override
  void initState() {
    super.initState();
    _loadChatTitles();
  }

  Future<void> _loadChatTitles() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String>? savedTitles = prefs.getStringList('chat_titles');
    if (savedTitles != null) {
      setState(() {
        chatTitles = savedTitles;
      });
    }
  }

  Future<void> _loadChat(String title) async {
    final prefs = await SharedPreferences.getInstance();
    final String? savedMessages = prefs.getString(title);

    if (savedMessages != null) {
      try {
        final List<dynamic> decodedMessages = jsonDecode(savedMessages);
        setState(() {
          currentChatTitle = title;
          messages = decodedMessages.map((message) {
            return {
              "sender": message["sender"].toString(),
              "text": message["text"].toString(),
            };
          }).toList();
          isNewChat = false;
        });
      } catch (e) {
        print("Error decoding messages: $e");
      }
    } else {
      setState(() {
        currentChatTitle = title;
        messages.clear();
        isNewChat = false;
      });
    }
  }

  Future<void> _saveChat() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(currentChatTitle, jsonEncode(messages));

    if (messages.isNotEmpty && isNewChat) {
      String firstMessage = messages.first["text"] ?? "New Chat";
      firstMessage = _generateShortTitle(firstMessage);

      if (!chatTitles.contains(firstMessage)) {
        chatTitles.add(firstMessage);
        await prefs.setStringList('chat_titles', chatTitles);
      }
      setState(() {
        currentChatTitle = firstMessage;
        isNewChat = false;
      });
    }
  }

  String _generateShortTitle(String text) {
    return text.length > 20 ? "${text.substring(0, 20)}..." : text;
  }

  void _startNewChat() {
    setState(() {
      messages.clear();
      currentChatTitle = "New Chat";
      isNewChat = true;
    });
  }

  Future<void> _deleteChat(String title) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(title);
    chatTitles.remove(title);
    await prefs.setStringList('chat_titles', chatTitles);
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Chat '$title' deleted")),
    );
  }

  Future<void> sendMessage(String userMessage) async {
    setState(() {
      messages.add({"sender": "user", "text": userMessage});
    });
    _saveChat();

    final url = Uri.parse(
        "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent?key=$apiKey");

    try {
      final response = await http.post(
        url,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "contents": [
            {
              "parts": [
                {"text": userMessage}
              ]
            }
          ]
        }),
      );

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        final botMessage = responseData["candidates"]?[0]["content"]?["parts"]
                ?[0]["text"] ??
            "Sorry, I didn't understand.";

        setState(() {
          messages.add({"sender": "bot", "text": botMessage});
        });
        _saveChat();
      } else {
        setState(() {
          messages.add({
            "sender": "bot",
            "text": "Error: ${response.statusCode} - ${response.body}"
          });
        });
        _saveChat();
      }
    } catch (e) {
      setState(() {
        messages.add({
          "sender": "bot",
          "text": "Error: Failed to send message. Please try again."
        });
      });
      _saveChat();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: Drawer(
        child: Column(
          children: [
            const DrawerHeader(
              decoration: BoxDecoration(color: Colors.blue),
              child: Center(
                child: Text("Saved Chats",
                    style: TextStyle(color: Colors.white, fontSize: 20)),
              ),
            ),
            Expanded(
              child: ListView(
                children: chatTitles.map((title) {
                  return ListTile(
                    leading: const Icon(Icons.chat_bubble_outline),
                    title: Text(title),
                    onTap: () {
                      _loadChat(title);
                      Navigator.pop(context);
                    },
                    trailing: IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () {
                        _deleteChat(title);
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.add),
              title: const Text("New Chat"),
              onTap: () {
                _startNewChat();
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
      appBar: AppBar(
        title: Text(currentChatTitle),
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              itemCount: messages.length,
              itemBuilder: (context, index) {
                final message = messages[index];
                final isUser = message["sender"] == "user";

                return Align(
                  alignment:
                      isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    margin:
                        const EdgeInsets.symmetric(vertical: 5, horizontal: 10),
                    decoration: BoxDecoration(
                      color: isUser ? Colors.blueAccent : Colors.grey[300],
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      message["text"] ?? "",
                      style: TextStyle(
                          color: isUser ? Colors.white : Colors.black),
                    ),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: InputDecoration(
                      hintText: "Type a message...",
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      contentPadding:
                          const EdgeInsets.symmetric(horizontal: 15),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.send, color: Colors.blue),
                  onPressed: () {
                    if (_controller.text.isNotEmpty) {
                      sendMessage(_controller.text);
                      _controller.clear();
                    }
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class JoystickControlPage extends StatefulWidget {
  const JoystickControlPage({super.key});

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

  void moveForward() => sendCommand("Forward", "Chair moving forward");
  void moveBackward() => sendCommand("Backward", "Chair moving backward");
  void moveLeft() => sendCommand("Left", "Chair moving left");
  void moveRight() => sendCommand("Right", "Chair moving right");
  void stopMovement() => sendCommand("Stop", "Chair stopped");

  @override
  void dispose() {
    _webSocketService.disconnect();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        //title: const Text("Joystick Control"),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      extendBodyBehindAppBar: true,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color.fromARGB(255, 60, 68, 255),
              Color.fromARGB(255, 97, 179, 194)
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
              child: Container(
                padding: const EdgeInsets.all(16.0),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black26,
                      blurRadius: 8,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: const Text(
                  "Use the joystick to control the chair:\n\n"
                  "⬆️ Up: Move Forward\n⬇️ Down: Move Backward\n"
                  "⬅️ Left: Move Left\n➡️ Right: Move Right\n"
                  "Release: Stop",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: Center(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black26,
                        blurRadius: 10,
                        spreadRadius: 3,
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.all(20),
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
                        stopMovement();
                      }
                    },
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(10),
                ),
                padding: const EdgeInsets.all(10),
                child: Text(
                  lastMessage,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
