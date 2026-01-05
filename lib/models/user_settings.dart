class UserSettings {
  final String? id;
  final String userId;
  final Map<String, dynamic> settings;
  final DateTime createdAt;
  final DateTime updatedAt;

  UserSettings({
    this.id,
    required this.userId,
    required this.settings,
    required this.createdAt,
    required this.updatedAt,
  });

  // Default settings
  static Map<String, dynamic> get defaultSettings => {
        'theme': 'dark',
        'privacy': {
          'activityVisibility': 'coach',
          'shareSessionTracks': true,
          'shareHeartRate': false,
          'hideStartLocation': false,
          'privacyRadius': 100,
        },
        'tracking': {
          'speedUnit': 'knots',
          'distanceUnit': 'km',
          'windUnit': 'kn',
          'gpsSampleRate': 2,
          'gpsAutoAdapt': true,
          'smoothing': 'low',
          'autoPause': true,
          'autoPauseThreshold': 1.0,
        },
        'devices': {
          'backgroundTracking': true,
          'lowDataMode': false,
        },
        'notifications': {
          'sessionStarted': true,
          'sessionInvited': true,
          'sessionEnded': true,
          'coachMessage': true,
          'weeklySummary': true,
          'quietHoursStart': '22:00',
          'quietHoursEnd': '07:00',
        },
        'coach': {
          'defaultSessionTemplate': '',
          'defaultCourseType': 'windward_leeward',
          'sessionSharing': 'invite_only',
          'showLiveRoster': true,
          'autoEndSessionMinutes': 30,
        },
        'integrations': {
          'stravaConnected': false,
          'stravaAutoSync': false,
        },
      };

  factory UserSettings.fromJson(Map<String, dynamic> json) {
    return UserSettings(
      id: json['id'] as String?,
      userId: json['user_id'] as String,
      settings: json['settings'] as Map<String, dynamic>? ?? defaultSettings,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'user_id': userId,
      'settings': settings,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  // Helper methods to get nested settings with defaults
  T getSetting<T>(String key, [T? defaultValue]) {
    final parts = key.split('.');
    dynamic value = settings;
    
    for (final part in parts) {
      if (value is Map<String, dynamic>) {
        value = value[part];
        if (value == null) {
          // Navigate default settings
          value = defaultSettings;
          for (final p in parts) {
            if (value is Map<String, dynamic>) {
              value = value[p];
            }
          }
          return (value as T?) ?? defaultValue as T;
        }
      } else {
        return defaultValue as T;
      }
    }
    
    return (value as T?) ?? defaultValue as T;
  }

  UserSettings copyWith({
    String? id,
    String? userId,
    Map<String, dynamic>? settings,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserSettings(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      settings: settings ?? this.settings,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  // Merge new settings into existing
  UserSettings mergeSettings(Map<String, dynamic> newSettings) {
    final merged = Map<String, dynamic>.from(settings);
    
    newSettings.forEach((key, value) {
      if (value is Map<String, dynamic> && merged[key] is Map<String, dynamic>) {
        merged[key] = {
          ...(merged[key] as Map<String, dynamic>),
          ...value,
        };
      } else {
        merged[key] = value;
      }
    });
    
    return copyWith(settings: merged);
  }
}

