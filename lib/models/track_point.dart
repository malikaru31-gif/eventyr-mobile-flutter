class TrackPoint {
  final double lat;
  final double lng;
  final DateTime timestamp;
  final double? speed;
  final double? heading;
  final double? altitude;

  TrackPoint({
    required this.lat,
    required this.lng,
    required this.timestamp,
    this.speed,
    this.heading,
    this.altitude,
  });

  Map<String, dynamic> toJson() {
    return {
      'lat': lat,
      'lng': lng,
      't': timestamp.toIso8601String(),
      if (speed != null) 'speed': speed,
      if (heading != null) 'hdg': heading,
      if (altitude != null) 'alt': altitude,
    };
  }

  factory TrackPoint.fromJson(Map<String, dynamic> json) {
    return TrackPoint(
      lat: (json['lat'] as num).toDouble(),
      lng: (json['lng'] as num).toDouble(),
      timestamp: DateTime.parse(json['t'] as String),
      speed: json['speed'] as double?,
      heading: json['hdg'] != null ? (json['hdg'] as num).toDouble() : null,
      altitude: json['alt'] != null ? (json['alt'] as num).toDouble() : null,
    );
  }
}

