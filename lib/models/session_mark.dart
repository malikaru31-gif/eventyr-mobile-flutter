class SessionMark {
  final String id;
  final String sessionId;
  final String createdBy;
  final String kind; // 'mark' or 'wind'
  final String? label;
  final double lat;
  final double lng;
  final DateTime timestamp;
  final DateTime createdAt;

  SessionMark({
    required this.id,
    required this.sessionId,
    required this.createdBy,
    required this.kind,
    this.label,
    required this.lat,
    required this.lng,
    required this.timestamp,
    required this.createdAt,
  });

  factory SessionMark.fromJson(Map<String, dynamic> json) {
    return SessionMark(
      id: json['id'] as String,
      sessionId: json['session_id'] as String,
      createdBy: json['created_by'] as String,
      kind: json['kind'] as String,
      label: json['label'] as String?,
      lat: (json['lat'] as num).toDouble(),
      lng: (json['lng'] as num).toDouble(),
      timestamp: DateTime.parse(json['t'] as String),
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'session_id': sessionId,
      'created_by': createdBy,
      'kind': kind,
      'label': label,
      'lat': lat,
      'lng': lng,
      't': timestamp.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
    };
  }

  bool get isWind => kind == 'wind';
}

