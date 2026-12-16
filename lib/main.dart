import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:wheeleasy/home_screen.dart';
import 'package:wheeleasy/sensor_data_provider.dart';
import 'package:wheeleasy/ServerConfig.dart';

import 'package:wheeleasy/authentication_screen.dart'; // Add this import

void main() async {
  WidgetsFlutterBinding.ensureInitialized(); // Required before async calls
  await ServerConfig.loadServerIp(); // Load saved IP address
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (context) => SensorDataProvider()),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'WheelEasy',
        theme: ThemeData.light().copyWith(
          primaryColor: Colors.blue,
          colorScheme: ColorScheme.fromSwatch().copyWith(
            secondary: Colors.blueAccent,
          ),
          visualDensity: VisualDensity.adaptivePlatformDensity,
        ),
        darkTheme: ThemeData.dark().copyWith(
          colorScheme: const ColorScheme.dark().copyWith(
            secondary: const Color.fromARGB(255, 255, 68, 140),
          ),
        ),
        themeMode: ThemeMode.system,
        home:
            const AuthenticationScreen(), // Changed from HomeScreen to AuthenticationScreen
        routes: {
          '/home': (context) =>
              const HomeScreen(), // Add this route for navigation after auth
        },
      ),
    );
  }
}
