import '../models/user_settings.dart';
import 'supabase_service.dart';

class SettingsService {
  /// Load user settings, creating default if not exists
  static Future<UserSettings> loadSettings(String userId) async {
    try {
      final response = await SupabaseService.client
          .from('user_settings')
          .select('*')
          .eq('user_id', userId)
          .maybeSingle();

      if (response != null) {
        return UserSettings.fromJson(response);
      } else {
        // Create default settings
        return await createDefaultSettings(userId);
      }
    } catch (e) {
      // If error, return default settings
      return UserSettings(
        userId: userId,
        settings: UserSettings.defaultSettings,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
    }
  }

  /// Create default settings for a user
  static Future<UserSettings> createDefaultSettings(String userId) async {
    final defaultSettings = UserSettings(
      userId: userId,
      settings: UserSettings.defaultSettings,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    try {
      final response = await SupabaseService.client
          .from('user_settings')
          .insert({
            'user_id': userId,
            'settings': UserSettings.defaultSettings,
          })
          .select()
          .single();

      return UserSettings.fromJson(response);
    } catch (e) {
      // If insert fails, return the default settings object anyway
      return defaultSettings;
    }
  }

  /// Save user settings
  static Future<UserSettings> saveSettings(UserSettings settings) async {
    try {
      final response = await SupabaseService.client
          .from('user_settings')
          .upsert({
            'user_id': settings.userId,
            'settings': settings.settings,
          })
          .select()
          .single();

      return UserSettings.fromJson(response);
    } catch (e) {
      rethrow;
    }
  }

  /// Update a specific setting path
  static Future<UserSettings> updateSetting(
    String userId,
    String key,
    dynamic value,
  ) async {
    final current = await loadSettings(userId);
    
    // Navigate to nested path and update
    final parts = key.split('.');
    final updatedSettings = Map<String, dynamic>.from(current.settings);
    
    if (parts.length == 1) {
      updatedSettings[parts[0]] = value;
    } else {
      dynamic target = updatedSettings;
      for (int i = 0; i < parts.length - 1; i++) {
        if (target[parts[i]] == null || target[parts[i]] is! Map<String, dynamic>) {
          target[parts[i]] = <String, dynamic>{};
        }
        target = target[parts[i]];
      }
      target[parts[parts.length - 1]] = value;
    }
    
    final updated = current.copyWith(settings: updatedSettings);
    return await saveSettings(updated);
  }

  /// Update multiple settings at once
  static Future<UserSettings> updateSettings(
    String userId,
    Map<String, dynamic> updates,
  ) async {
    final current = await loadSettings(userId);
    final updated = current.mergeSettings(updates);
    return await saveSettings(updated);
  }
}

