import 'package:shared_preferences/shared_preferences.dart';

class ServerConfig {
  static String serverIp = '192.168.137.133'; // Default IP

  static Future<void> saveServerIp(String ip) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString('serverIp', ip);
    serverIp = ip;
  }

  static Future<void> loadServerIp() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    serverIp = prefs.getString('serverIp') ?? serverIp;
  }
}
