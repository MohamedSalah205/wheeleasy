import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:wheeleasy/ServerConfig.dart';

class AlertsPage extends StatefulWidget {
  final Function()? onNotificationsRead;
  final Function()? onNotificationsClear;

  const AlertsPage({
    super.key,
    this.onNotificationsRead,
    this.onNotificationsClear,
  });

  @override
  _AlertsPageState createState() => _AlertsPageState();
}

class _AlertsPageState extends State<AlertsPage> {
  List<Map<String, dynamic>> alerts = [];
  late WebSocketChannel _channel;
  final GlobalKey<RefreshIndicatorState> _refreshIndicatorKey =
      GlobalKey<RefreshIndicatorState>();
  bool _isLoading = false;
  StreamSubscription? _webSocketSubscription;
  Timer? _reconnectTimer;
  Timer? _distanceCheckTimer;

  @override
  void initState() {
    super.initState();
    _initializeData();
    // Check for distance warnings every 30 seconds
    _distanceCheckTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      _fetchDistanceWarnings();
    });
  }

  @override
  void dispose() {
    _webSocketSubscription?.cancel();
    _reconnectTimer?.cancel();
    _distanceCheckTimer?.cancel();
    _channel.sink.close();
    super.dispose();
  }

  Future<void> _initializeData() async {
    await _loadAlerts();
    _connectToWebSocket();
    await _fetchDistanceWarnings();
  }

  Future<void> _loadAlerts() async {
    if (!mounted) return;

    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final alertsJson = prefs.getStringList('alerts') ?? [];

      if (!mounted) return;

      setState(() {
        alerts = alertsJson.map((alert) {
          try {
            final decoded = jsonDecode(alert);
            return {
              'message': decoded['message']?.toString() ?? 'No message',
              'time': decoded['time']?.toString() ?? DateTime.now().toString(),
              'isRead': decoded['isRead'] ?? false,
              'type': decoded['type']?.toString() ?? 'generic'
            };
          } catch (e) {
            debugPrint("Error decoding alert: $e");
            return {
              'message': alert,
              'time': DateTime.now().toString(),
              'isRead': false,
              'type': 'generic'
            };
          }
        }).toList();
      });
    } catch (e) {
      debugPrint("Error loading alerts: $e");
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _fetchDistanceWarnings() async {
    try {
      final response = await http.get(
        Uri.parse(
            'http://${ServerConfig.serverIp}:8080/api/sensors/check-distance-warning'),
      );

      if (response.statusCode == 200) {
        dynamic responseData;

        try {
          // First try to parse as JSON
          responseData = jsonDecode(response.body);
        } catch (e) {
          // If JSON parsing fails, treat as plain text
          responseData = response.body;
        }

        // Handle both single string and structured data
        final warnings = responseData is List
            ? responseData
            : (responseData is Map
                ? [responseData]
                : [
                    {'message': responseData.toString()}
                  ]);

        for (var warning in warnings) {
          final newAlert = {
            'message': warning is Map
                ? warning['message']?.toString() ?? 'Distance warning'
                : warning.toString(),
            'time': warning is Map
                ? warning['time']?.toString() ?? DateTime.now().toString()
                : DateTime.now().toString(),
            'isRead': false,
            'type': 'distance_warning'
          };

          final isDuplicate = alerts.any((alert) =>
              alert['message'] == newAlert['message'] &&
              alert['time'] == newAlert['time']);

          if (!isDuplicate && mounted) {
            setState(() {
              alerts.insert(0, newAlert);
            });
            await _saveAlerts();
            widget.onNotificationsClear?.call();

            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('New distance warning: ${newAlert['message']}'),
                duration: const Duration(seconds: 3),
              ),
            );
          }
        }
      }
    } catch (e) {
      debugPrint("Error fetching distance warnings: $e");
      // You might want to show this error to the user in a SnackBar
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to check distance warnings: ${e.toString()}'),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  void _connectToWebSocket() {
    try {
      _channel = WebSocketChannel.connect(
        Uri.parse('ws://${ServerConfig.serverIp}:5000/alerts'),
      );

      _reconnectTimer?.cancel();
      _reconnectTimer = null;

      _channel.sink.add(jsonEncode({'action': 'get_latest'}));

      _webSocketSubscription = _channel.stream.listen(
        _handleWebSocketMessage,
        onError: (error) {
          debugPrint("WebSocket error: $error");
          _scheduleReconnect();
        },
        onDone: () {
          debugPrint("WebSocket connection closed");
          _scheduleReconnect();
        },
      );
    } catch (e) {
      debugPrint("Error connecting to WebSocket: $e");
      _scheduleReconnect();
    }
  }

  void _scheduleReconnect() {
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(const Duration(seconds: 5), _connectToWebSocket);
  }

  void _handleWebSocketMessage(dynamic message) {
    try {
      debugPrint("Received WebSocket message: $message");
      final data = jsonDecode(message);

      if (data['action'] == 'get_latest' && data['alert'] != null) {
        final newAlert = {
          'message': data['alert'].toString(),
          'time': data['time']?.toString() ?? DateTime.now().toString(),
          'isRead': false,
          'type': 'websocket'
        };

        final isDuplicate = alerts.any((alert) =>
            alert['message'] == newAlert['message'] &&
            alert['time'] == newAlert['time']);

        if (!isDuplicate && mounted) {
          setState(() {
            alerts.insert(0, newAlert);
          });
          _saveAlerts();
          widget.onNotificationsClear?.call();

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('New alert: ${newAlert['message']}'),
              duration: const Duration(seconds: 3),
            ),
          );
        }
      }
    } catch (e) {
      debugPrint("Error processing WebSocket message: $e");
    }
  }

  Future<void> _saveAlerts() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
        'alerts',
        alerts.map((alert) => jsonEncode(alert)).toList(),
      );
      await _updateUnreadCount();
    } catch (e) {
      debugPrint("Error saving alerts: $e");
    }
  }

  Future<void> _updateUnreadCount() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final unreadCount = alerts.where((alert) => !alert['isRead']).length;
      await prefs.setInt('unread_count', unreadCount);
      await prefs.setBool('has_unread_alerts', unreadCount > 0);

      if (unreadCount == 0) {
        widget.onNotificationsRead?.call();
      } else {
        widget.onNotificationsClear?.call();
      }
    } catch (e) {
      debugPrint("Error updating unread count: $e");
    }
  }

  Future<void> _handleRefresh() async {
    _channel.sink.add(jsonEncode({'action': 'get_latest'}));
      await _loadAlerts();
    await _fetchDistanceWarnings();
  }

  Future<void> _deleteAlert(int index) async {
    if (!mounted) return;

    setState(() => alerts.removeAt(index));
    await _saveAlerts();
    widget.onNotificationsClear?.call();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Alert deleted')),
    );
  }

  Future<void> _toggleReadStatus(int index) async {
    if (!mounted) return;

    setState(() => alerts[index]['isRead'] = !alerts[index]['isRead']);
    await _saveAlerts();
    widget.onNotificationsRead?.call();
  }

  Future<void> _markAllAsRead() async {
    if (!mounted) return;

    setState(() {
      for (var alert in alerts) {
        alert['isRead'] = true;
      }
    });
    await _saveAlerts();
    widget.onNotificationsRead?.call();
  }

  Future<void> _markAllAsUnread() async {
    if (!mounted) return;

    setState(() {
      for (var alert in alerts) {
        alert['isRead'] = false;
      }
    });
    await _saveAlerts();
    widget.onNotificationsClear?.call();
  }

  Future<void> _deleteAllAlerts() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Clear All Alerts"),
        content: const Text("Are you sure you want to delete all alerts?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text("Clear All", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      setState(() => alerts.clear());
      await _saveAlerts();
      widget.onNotificationsClear?.call();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('All alerts cleared')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Alerts'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_sweep),
            onPressed: _deleteAllAlerts,
            tooltip: 'Clear All',
          ),
          IconButton(
            icon: const Icon(Icons.done_all),
            onPressed: _markAllAsRead,
            tooltip: 'Mark All Read',
          ),
          IconButton(
            icon: const Icon(Icons.markunread),
            onPressed: _markAllAsUnread,
            tooltip: 'Mark All Unread',
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              _refreshIndicatorKey.currentState?.show();
              _channel.sink.add(jsonEncode({'action': 'get_latest'}));
                        },
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              key: _refreshIndicatorKey,
              onRefresh: _handleRefresh,
              child: alerts.isEmpty
                  ? const Center(child: Text('No alerts yet.'))
                  : ListView.builder(
                      itemCount: alerts.length,
                      itemBuilder: (context, index) {
                        final alert = alerts[index];
                        final isRead = alert['isRead'] == true;
                        final isDistanceWarning =
                            alert['type'] == 'distance_warning';

                        return Dismissible(
                          key: Key(
                              '${alert['message']}_${alert['time']}_$index'),
                          direction: DismissDirection.horizontal,
                          background: Container(
                            color: Colors.red,
                            alignment: Alignment.centerLeft,
                            padding: const EdgeInsets.only(left: 20),
                            child:
                                const Icon(Icons.delete, color: Colors.white),
                          ),
                          secondaryBackground: Container(
                            color: isRead ? Colors.blue : Colors.green,
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 20),
                            child: Icon(
                              isRead ? Icons.markunread : Icons.done_all,
                              color: Colors.white,
                            ),
                          ),
                          confirmDismiss: (direction) async {
                            if (direction == DismissDirection.startToEnd) {
                              return await showDialog<bool>(
                                context: context,
                                builder: (context) => AlertDialog(
                                  title: const Text("Confirm Delete"),
                                  content: const Text(
                                      "Are you sure you want to delete this alert?"),
                                  actions: [
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.of(context).pop(false),
                                      child: const Text("Cancel"),
                                    ),
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.of(context).pop(true),
                                      child: const Text("Delete",
                                          style: TextStyle(color: Colors.red)),
                                    ),
                                  ],
                                ),
                              );
                            } else {
                              await _toggleReadStatus(index);
                              return false;
                            }
                          },
                          onDismissed: (direction) {
                            if (direction == DismissDirection.startToEnd) {
                              _deleteAlert(index);
                            }
                          },
                          child: Card(
                            margin: const EdgeInsets.all(8),
                            color: isRead
                                ? Colors.grey[200]
                                : isDistanceWarning
                                    ? Colors.orange[50]
                                    : Colors.blue[50],
                            child: ListTile(
                              leading: Icon(
                                isDistanceWarning
                                    ? Icons.warning
                                    : isRead
                                        ? Icons.notifications_none
                                        : Icons.notifications_active,
                                color: isDistanceWarning
                                    ? Colors.orange
                                    : isRead
                                        ? Colors.grey
                                        : Colors.blue,
                              ),
                              title: Text(
                                alert['message']?.toString() ?? 'No message',
                                style: TextStyle(
                                  fontWeight: isRead
                                      ? FontWeight.normal
                                      : FontWeight.bold,
                                  color: isDistanceWarning
                                      ? Colors.orange[800]
                                      : null,
                                ),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(alert['time']?.toString() ?? ''),
                                  if (isDistanceWarning)
                                    Text('Distance Warning',
                                        style: TextStyle(
                                            color: Colors.orange[800],
                                            fontSize: 12)),
                                ],
                              ),
                              trailing: IconButton(
                                icon: const Icon(Icons.delete_outline),
                                onPressed: () => _deleteAlert(index),
                              ),
                              onTap: () => _toggleReadStatus(index),
                            ),
                          ),
                        );
                      },
                    ),
            ),
    );
  }
}
