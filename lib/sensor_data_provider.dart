import 'package:flutter/material.dart';
import 'package:wheeleasy/ApiService%20.dart';
import 'package:wheeleasy/SensorData%20.dart';

class SensorDataProvider with ChangeNotifier {
  List<SensorData>? _sensorDataList;
  bool _isLoading = false;

  List<SensorData>? get sensorDataList => _sensorDataList;
  bool get isLoading => _isLoading;

  Future<void> fetchSensorData() async {
    _isLoading = true;
    notifyListeners();
    try {
      final apiService = ApiService();
      _sensorDataList = (await apiService.fetchSensorData())
          as List<SensorData>?; // Fetch list of sensor data
    } catch (e) {
      print("Error fetching data: $e");
      _sensorDataList = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
