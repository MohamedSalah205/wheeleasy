import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:wheeleasy/ServerConfig.dart';
import 'package:wheeleasy/home_screen.dart';
import 'dart:convert';
import 'weather_service.dart';

class HomePage extends StatefulWidget {
  final String selectedMode;
  final Function(String) onModeChange;

  const HomePage({
    super.key,
    required this.selectedMode,
    required this.onModeChange,
  });

  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late String _selectedMode;
  late Future<Map<String, dynamic>> weatherFuture;
  WeatherService weatherService = WeatherService();

  @override
  void initState() {
    super.initState();
    _selectedMode = widget.selectedMode;
    weatherFuture = weatherService.fetchWeather();
  }

  void _selectMode(String mode) async {
    setState(() {
      _selectedMode = mode;
    });

    widget.onModeChange(mode);

    // Automatically navigate to Controls tab if App mode is selected
    if (mode == "App") {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (context) =>
                  const HomeScreen(initialIndex: 2), // 2 is the index for Controls
            ),
          );
        }
      });
    }

    int modeValue;
    switch (mode) {
      case "Joystick":
        modeValue = 1;
        break;
      case "App":
        modeValue = 2;
        break;
      case "Microphone":
        modeValue = 3;
        break;
      default:
        return;
    }

    String apiUrl = "http://${ServerConfig.serverIp}:8080/api/sensors/mode";

    try {
      final response = await http.post(
        Uri.parse(apiUrl),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"mode": modeValue}),
      );

      if (response.statusCode == 200) {
        print("Mode sent successfully: $modeValue");
      } else {
        print("Failed to send mode. Status code: ${response.statusCode}");
      }
    } catch (e) {
      print("Error sending mode: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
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
      child: SingleChildScrollView(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 20.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildWeatherCard(),
                const SizedBox(height: 15),
                _buildModeSelectionCard(),
                const SizedBox(height: 15),
                _buildChangeIpButton(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWeatherCard() {
    return SizedBox(
      width: MediaQuery.of(context).size.width * 0.9,
      child: Card(
        elevation: 8,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        color: Colors.white.withOpacity(0.9),
        child: SizedBox(
          height: 200,
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: FutureBuilder<Map<String, dynamic>>(
              future: weatherFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                } else if (snapshot.hasError) {
                  String errorMessage = "An error occurred.";
                  if (snapshot.error.toString().contains("SocketException")) {
                    errorMessage = "No internet connection.";
                  } else if (snapshot.error.toString().contains("Location")) {
                    errorMessage = "Location services disabled.";
                  }

                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.error, color: Colors.red, size: 40),
                        const SizedBox(height: 10),
                        Text(
                          errorMessage,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 10),
                        ElevatedButton(
                          onPressed: () {
                            setState(() {
                              weatherFuture = weatherService.fetchWeather();
                            });
                          },
                          child: const Text("Retry"),
                        ),
                      ],
                    ),
                  );
                } else if (!snapshot.hasData) {
                  return const Center(
                      child: Text("No weather data available."));
                } else {
                  var weatherData = snapshot.data!;
                  String city = weatherData["name"];
                  double temperature = weatherData["main"]["temp"];
                  String description = weatherData["weather"][0]["description"];
                  String iconCode = weatherData["weather"][0]["icon"];

                  return Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        "📍 $city",
                        style: const TextStyle(
                            fontSize: 22, fontWeight: FontWeight.bold),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      Image.network(
                        "https://openweathermap.org/img/wn/$iconCode@2x.png",
                        width: 60,
                        height: 60,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        "🌡️ ${temperature.toStringAsFixed(1)}°C",
                        style: const TextStyle(fontSize: 18),
                      ),
                      Text(
                        description,
                        style: const TextStyle(fontSize: 16),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  );
                }
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildModeSelectionCard() {
    return SizedBox(
      width: MediaQuery.of(context).size.width * 0.9,
      child: Card(
        elevation: 8,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        color: Colors.white.withOpacity(0.9),
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                "Select a Mode:",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 12),
              _buildModeButton("Microphone", Icons.mic, Colors.red),
              _buildModeButton("App", Icons.apps, Colors.blue),
              _buildModeButton("Joystick", Icons.videogame_asset, Colors.green),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildModeButton(String mode, IconData icon, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: () => _selectMode(mode),
          icon: Icon(icon, color: Colors.white),
          label: Text(
            mode,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: _selectedMode == mode ? color : Colors.grey[400],
            foregroundColor: Colors.white,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
        ),
      ),
    );
  }

  Widget _buildChangeIpButton() {
    return ElevatedButton.icon(
      onPressed: () => _showChangeIpDialog(),
      icon: const Icon(Icons.settings),
      label: const Text("Change Server IP"),
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.orange,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      ),
    );
  }

  void _showChangeIpDialog() {
    TextEditingController ipController =
        TextEditingController(text: ServerConfig.serverIp);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Enter New Server IP"),
        content: TextField(
          controller: ipController,
          decoration: const InputDecoration(hintText: "192.168.1.100"),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () async {
              String newIp = ipController.text.trim();
              if (newIp.isNotEmpty) {
                await ServerConfig.saveServerIp(newIp);
                setState(() {});
                Navigator.pop(context);
              }
            },
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }
}
