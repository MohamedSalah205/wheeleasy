class SensorData {
  final String work;
  final double distanceL;
  final double distanceR;
  final double distanceF;
  final double distanceB;
  final String heart;
  final double? gpsLng;
  final double? gpsAtd;

  var gpsAccuracy;

  SensorData({
    required this.work,
    required this.distanceL,
    required this.distanceR,
    required this.distanceF,
    required this.distanceB,
    required this.heart,
    this.gpsLng,
    this.gpsAtd,
  });

  factory SensorData.fromJson(Map<String, dynamic> json) {
    double? parseGpsValue(dynamic value) {
      if (value == null) return null;
      if (value is String) {
        try {
          return double.parse(value);
        } catch (e) {
          return null; // Return null if the value can't be parsed
        }
      } else if (value is double) {
        return value; // Already a valid double
      }
      return null; // Return null for any other types
    }

    return SensorData(
      work: json['work'] ?? '',
      distanceL: json['distanceL']?.toDouble() ?? 0.0,
      distanceR: json['distanceR']?.toDouble() ?? 0.0,
      distanceF: json['distanceF']?.toDouble() ?? 0.0,
      distanceB: json['distanceB']?.toDouble() ?? 0.0,
      heart: json['heart'] ?? '',
      gpsLng: parseGpsValue(json['gpsLng']),
      gpsAtd: parseGpsValue(json['gpsAtd']),
    );
  }
}
