import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:wheeleasy/sensor_data_provider.dart';

class LiveLocationMap extends StatefulWidget {
  final double? latitude;
  final double? longitude;

  const LiveLocationMap({
    super.key,
    this.latitude,
    this.longitude,
  });

  @override
  State<LiveLocationMap> createState() => _LiveLocationMapState();
}

class _LiveLocationMapState extends State<LiveLocationMap> {
  late final MapController _mapController;
  final List<LatLng> _path = [];
  LatLng? _currentPosition;
  DateTime? _lastUpdateTime;
  double? _accuracy;
  bool _isMapReady = false;
  bool _isInitialPositionSet = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _initializePosition();
  }

  void _initializePosition() {
    if (widget.latitude != null && widget.longitude != null) {
      if (_isValidCoordinate(widget.latitude!, widget.longitude!)) {
        _updatePosition(
          LatLng(widget.latitude!, widget.longitude!),
          accuracy: 10.0,
        );
        _isInitialPositionSet = true;
      } else {
        _errorMessage = 'Initial position has invalid coordinates';
      }
    }
  }

  bool _isValidCoordinate(double latitude, double longitude) {
    return latitude >= -90 &&
        latitude <= 90 &&
        longitude >= -180 &&
        longitude <= 180;
  }

  void _updatePosition(LatLng newPosition, {double? accuracy}) {
    if (!_isValidCoordinate(newPosition.latitude, newPosition.longitude)) {
      debugPrint('Invalid coordinates received: $newPosition');
      if (mounted) {
        setState(() {
          _errorMessage =
              'Invalid GPS coordinates: ${newPosition.latitude}, ${newPosition.longitude}';
        });
      }
      return;
    }

    if (!mounted) return;

    setState(() {
      _currentPosition = newPosition;
      _path.add(newPosition);
      _accuracy = accuracy;
      _lastUpdateTime = DateTime.now();
      _errorMessage = null;

      // Limit path history to 500 points
      if (_path.length > 500) {
        _path.removeRange(0, _path.length - 500);
      }

      // Only move map if it's ready and we have a position
      if (_isMapReady && _currentPosition != null) {
        _mapController.move(_currentPosition!, _mapController.camera.zoom);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Live Location Tracker'),
        actions: [
          if (_lastUpdateTime != null)
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Text(
                'Updated: ${_lastUpdateTime!.toLocal().toString().substring(11, 19)}',
                style: const TextStyle(fontSize: 14),
              ),
            ),
        ],
      ),
      body: Consumer<SensorDataProvider>(
        builder: (context, provider, child) {
          final sensorData = provider.sensorDataList?.last;
          if (sensorData != null &&
              sensorData.gpsAtd != null &&
              sensorData.gpsLng != null) {
            if (_isValidCoordinate(sensorData.gpsAtd!, sensorData.gpsLng!)) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                _updatePosition(
                  LatLng(sensorData.gpsAtd!, sensorData.gpsLng!),
                  accuracy: sensorData.gpsAccuracy,
                );
              });
            } else {
              _errorMessage = 'Received invalid GPS data';
            }
          }

          return _buildContent(provider);
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _centerMap,
        tooltip: 'Center map',
        child: const Icon(Icons.my_location),
      ),
    );
  }

  Widget _buildContent(SensorDataProvider provider) {
    if (_errorMessage != null) {
      return _buildErrorState(_errorMessage!);
    }

    if (provider.isLoading && !_isInitialPositionSet) {
      return _buildLoadingState();
    }

    if (provider.sensorDataList == null || provider.sensorDataList!.isEmpty) {
      return _buildNoDataState();
    }

    if (_currentPosition == null) {
      return _buildAcquiringPositionState();
    }

    return _buildMapWithData();
  }

  Widget _buildLoadingState() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text('Initializing map...'),
        ],
      ),
    );
  }

  Widget _buildNoDataState() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.location_off, size: 48),
          SizedBox(height: 16),
          Text('No location data available'),
        ],
      ),
    );
  }

  Widget _buildAcquiringPositionState() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text('Acquiring GPS position...'),
        ],
      ),
    );
  }

  Widget _buildErrorState(String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 48, color: Colors.red),
          const SizedBox(height: 16),
          Text(
            message,
            style: const TextStyle(color: Colors.red, fontSize: 16),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          const Text(
            'Please check your GPS connection',
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _errorMessage = null;
              });
              _initializePosition();
            },
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildMapWithData() {
    // Final validation check before building the map
    if (_currentPosition == null ||
        !_isValidCoordinate(
            _currentPosition!.latitude, _currentPosition!.longitude)) {
      return _buildErrorState('Current position is invalid');
    }

    return Stack(
      children: [
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: _currentPosition!,
            initialZoom: 17.0,
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
            ),
            onMapReady: () {
              if (mounted) {
                setState(() {
                  _isMapReady = true;
                });
                // Center map once it's ready
                _mapController.move(
                    _currentPosition!, _mapController.camera.zoom);
              }
            },
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.example.wheeleasy',
            ),
            if (_path.length > 1)
              PolylineLayer(
                polylines: [
                  Polyline(
                    points: _path,
                    strokeWidth: 4.0,
                    color: Colors.blue.withOpacity(0.7),
                  ),
                ],
              ),
            MarkerLayer(
              markers: [
                Marker(
                  point: _currentPosition!,
                  width: 40,
                  height: 40,
                  child: _buildLocationMarker(),
                ),
              ],
            ),
          ],
        ),
        _buildLocationInfoCard(),
      ],
    );
  }

  Widget _buildLocationMarker() {
    return Stack(
      alignment: Alignment.center,
      children: [
        if (_accuracy != null)
          Container(
            width: _accuracy! * 2,
            height: _accuracy! * 2,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.blue.withOpacity(0.2),
            ),
          ),
        const Icon(
          Icons.location_pin,
          size: 30,
          color: Colors.red,
        ),
      ],
    );
  }

  Widget _buildLocationInfoCard() {
    return Positioned(
      bottom: 20,
      left: 20,
      child: Material(
        elevation: 4,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.9),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildInfoRow(
                  'Latitude', _currentPosition!.latitude.toStringAsFixed(6)),
              const SizedBox(height: 4),
              _buildInfoRow(
                  'Longitude', _currentPosition!.longitude.toStringAsFixed(6)),
              if (_accuracy != null) ...[
                const SizedBox(height: 4),
                _buildInfoRow('Accuracy', '${_accuracy!.toStringAsFixed(1)}m'),
              ],
              if (_lastUpdateTime != null) ...[
                const SizedBox(height: 4),
                _buildInfoRow('Updated',
                    _lastUpdateTime!.toLocal().toString().substring(11, 19)),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$label: ',
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          value,
          style: const TextStyle(fontSize: 14),
        ),
      ],
    );
  }

  void _centerMap() {
    if (_currentPosition != null &&
        _isMapReady &&
        _isValidCoordinate(
            _currentPosition!.latitude, _currentPosition!.longitude)) {
      _mapController.move(_currentPosition!, _mapController.camera.zoom);
    }
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }
}
