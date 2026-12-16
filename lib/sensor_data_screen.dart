import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:wheeleasy/SensorData%20.dart';
import 'package:wheeleasy/sensor_data_provider.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:wheeleasy/live_location_map.dart';

class SensorDataScreen extends StatefulWidget {
  const SensorDataScreen({super.key});

  @override
  _SensorDataScreenState createState() => _SensorDataScreenState();
}

class _SensorDataScreenState extends State<SensorDataScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _fetchData();
    _timer = Timer.periodic(const Duration(seconds: 3), (timer) {
      _fetchData();
    });
  }

  void _fetchData() {
    Provider.of<SensorDataProvider>(context, listen: false).fetchSensorData();
  }

  @override
  void dispose() {
    _timer?.cancel(); // Cancel the timer to prevent memory leaks
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Consumer<SensorDataProvider>(
          builder: (context, provider, child) {
            if (provider.isLoading) {
              return const CircularProgressIndicator();
            } else if (provider.sensorDataList == null ||
                provider.sensorDataList!.isEmpty) {
              return const Text('No data available');
            } else {
              final sensorData = provider.sensorDataList!.last;
              return Padding(
                padding: const EdgeInsets.all(16.0),
                child: ListView(
                  children: [
                    _buildSensorCard(
                      label: 'Work',
                      value: sensorData.work == "n" ? 'Working' : 'Not Working',
                      valueColor:
                          sensorData.work == "n" ? Colors.green : Colors.red,
                      icon: sensorData.work == "n"
                          ? FontAwesomeIcons.checkCircle
                          : FontAwesomeIcons.timesCircle,
                    ),
                    const SizedBox(height: 10),
                    _buildSensorCard(
                      label: 'Heart Rate',
                      value: sensorData.heart.toString(),
                      icon: FontAwesomeIcons.heart,
                    ),
                    const SizedBox(height: 10),
                    _buildDirectionsCard(sensorData),
                    const SizedBox(height: 10),
                    _buildLocationCard(sensorData),
                  ],
                ),
              );
            }
          },
        ),
      ),
    );
  }

  Widget _buildSensorCard({
    required String label,
    required String value,
    Color? valueColor,
    IconData? icon,
  }) {
    return Card(
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            Icon(icon ?? FontAwesomeIcons.circle,
                size: 24, color: Colors.blueAccent),
            const SizedBox(width: 10),
            Expanded(child: Text(label, style: const TextStyle(fontSize: 16))),
            Text(
              value,
              style: TextStyle(
                  fontSize: 16, fontWeight: FontWeight.bold, color: valueColor),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDirectionsCard(SensorData sensorData) {
    return Card(
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            const Text('Directions',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const Divider(),
            _buildSensorRow(FontAwesomeIcons.arrowLeft, 'Distance Left',
                sensorData.distanceL.toString()),
            _buildSensorRow(FontAwesomeIcons.arrowRight, 'Distance Right',
                sensorData.distanceR.toString()),
            _buildSensorRow(FontAwesomeIcons.arrowUp, 'Distance Forward',
                sensorData.distanceF.toString()),
            _buildSensorRow(FontAwesomeIcons.arrowDown, 'Distance Back',
                sensorData.distanceB.toString()),
          ],
        ),
      ),
    );
  }

  Widget _buildSensorRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          Icon(icon, size: 24, color: Colors.blueAccent),
          const SizedBox(width: 10),
          Expanded(child: Text(label, style: const TextStyle(fontSize: 16))),
          Text(value,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildLocationCard(SensorData sensorData) {
    return GestureDetector(
      onTap: () {
        if (sensorData.gpsAtd != null && sensorData.gpsLng != null) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => LiveLocationMap(
                latitude: sensorData.gpsAtd!,
                longitude: sensorData.gpsLng!,
              ),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('No GPS data to show on map')),
          );
        }
      },
      child: Card(
        elevation: 6,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              const Text('GPS Location',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const Divider(),
              _buildSensorRow(FontAwesomeIcons.globe, 'Longitude',
                  sensorData.gpsLng?.toString() ?? 'N/A'),
              _buildSensorRow(FontAwesomeIcons.mapMarkerAlt, 'Latitude',
                  sensorData.gpsAtd?.toString() ?? 'N/A'),
            ],
          ),
        ),
      ),
    );
  }
}
