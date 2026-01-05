class Session {
  final String id;
  final String coachUserId;
  final String? title;
  final String status; // 'live' or 'ended'
  final DateTime startAt;
  final DateTime? endAt;
  final DateTime createdAt;

  Session({
    required this.id,
    required this.coachUserId,
    this.title,
    required this.status,
    required this.startAt,
    this.endAt,
    required this.createdAt,
  });

  factory Session.fromJson(Map<String, dynamic> json) {
    return Session(
      id: json['id'] as String,
      coachUserId: json['coach_user_id'] as String,
      title: json['title'] as String?,
      status: json['status'] as String,
      startAt: DateTime.parse(json['start_at'] as String),
      endAt: json['end_at'] != null
          ? DateTime.parse(json['end_at'] as String)
          : null,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'coach_user_id': coachUserId,
      'title': title,
      'status': status,
      'start_at': startAt.toIso8601String(),
      'end_at': endAt?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
    };
  }

  bool get isLive => status == 'live';
}

