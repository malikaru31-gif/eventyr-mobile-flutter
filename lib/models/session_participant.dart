class SessionParticipant {
  final String id;
  final String sessionId;
  final String userId;
  final String role; // 'coach' or 'athlete'
  final String? displayName;
  final DateTime joinedAt;
  final String? fullName;

  SessionParticipant({
    required this.id,
    required this.sessionId,
    required this.userId,
    required this.role,
    this.displayName,
    required this.joinedAt,
    this.fullName,
  });

  factory SessionParticipant.fromJson(Map<String, dynamic> json) {
    return SessionParticipant(
      id: json['id'] as String,
      sessionId: json['session_id'] as String,
      userId: json['user_id'] as String,
      role: json['role'] as String,
      displayName: json['display_name'] as String?,
      joinedAt: DateTime.parse(json['joined_at'] as String),
      fullName: json['full_name'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'session_id': sessionId,
      'user_id': userId,
      'role': role,
      'display_name': displayName,
      'joined_at': joinedAt.toIso8601String(),
      'full_name': fullName,
    };
  }
}

