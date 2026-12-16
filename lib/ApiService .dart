import 'dart:convert';
import 'dart:async';
import 'package:http/http.dart' as http;
import 'package:wheeleasy/SensorData%20.dart';
import 'package:wheeleasy/ServerConfig.dart'; // Import ServerConfig

class ApiService {
  String get baseUrl => 'http://${ServerConfig.serverIp}:8080/api/sensors';

  Future<List<SensorData>> fetchSensorData() async {
    try {
      final response = await http
          .get(Uri.parse(baseUrl))
          .timeout(const Duration(seconds: 10));

      print('Response status: ${response.statusCode}');
      print('Response body: ${response.body}');

      if (response.statusCode == 200) {
        List<dynamic> dataList = jsonDecode(response.body);
        return dataList.map((item) => SensorData.fromJson(item)).toList();
      } else {
        throw Exception('Failed to load data: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching data: $e');
      throw Exception('Failed to load data');
    }
  }
}
