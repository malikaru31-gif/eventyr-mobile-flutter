import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import '../../services/supabase_service.dart';
import '../../services/settings_service.dart';
import '../../models/user_settings.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_scaffold.dart';
import '../../widgets/section_header.dart';
import '../../widgets/info_card.dart';
import '../../providers/theme_provider.dart';
import '../profile/profile_screen.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:io';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  UserSettings? _settings;
  bool _isLoading = true;
  bool _isCoach = false;
  String? _userEmail;
  String? _userName;
  String? _appVersion;
  String? _buildNumber;

  @override
  void initState() {
    super.initState();
    _loadData();
    _loadAppInfo();
  }

  Future<void> _loadAppInfo() async {
    try {
      final info = await PackageInfo.fromPlatform();
      setState(() {
        _appVersion = info.version;
        _buildNumber = info.buildNumber;
      });
    } catch (e) {
      // Package info not available
    }
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final user = SupabaseService.client.auth.currentUser;
      if (user == null) return;

      // Load profile
      final profileResponse = await SupabaseService.client
          .from('profiles')
          .select('full_name, is_coach')
          .eq('user_id', user.id)
          .maybeSingle();

      setState(() {
        _userEmail = user.email;
        _userName = profileResponse?['full_name'] ?? user.email?.split('@')[0];
        _isCoach = profileResponse?['is_coach'] ?? false;
      });

      // Load settings
      final settings = await SettingsService.loadSettings(user.id);
      
      // Apply theme from settings if available
      final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
      final themeSetting = settings.getSetting<String>('theme', 'dark');
      if (themeSetting == 'light') {
        await themeProvider.setThemeMode(ThemeMode.light);
      } else {
        await themeProvider.setThemeMode(ThemeMode.dark);
      }
      
      setState(() {
        _settings = settings;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading settings: $e')),
        );
      }
    }
  }

  Future<void> _saveSetting(String key, dynamic value) async {
    if (_settings == null) return;

    try {
      final user = SupabaseService.client.auth.currentUser;
      if (user == null) return;

      final updated = await SettingsService.updateSetting(
        user.id,
        key,
        value,
      );

      setState(() {
        _settings = updated;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving setting: $e')),
        );
      }
    }
  }

  T? _getSetting<T>(String key, [T? defaultValue]) {
    return _settings?.getSetting<T>(key, defaultValue) ?? defaultValue;
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return AppScaffold(
        title: 'Settings',
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return AppScaffold(
      title: 'Settings',
      body: RefreshIndicator(
        onRefresh: _loadData,
        color: AppTheme.accentTeal,
        child: ListView(
          padding: const EdgeInsets.all(AppTheme.spacing16),
          children: [
            // Account & Profile Section
            _buildAccountSection(),

            const SizedBox(height: AppTheme.spacing32),

            // Appearance Section
            _buildAppearanceSection(),

            const SizedBox(height: AppTheme.spacing32),

            // Privacy & Sharing Section
            _buildPrivacySection(),

            const SizedBox(height: AppTheme.spacing32),

            // Devices & Permissions Section
            _buildDevicesSection(),

            const SizedBox(height: AppTheme.spacing32),

            // Tracking & Data Preferences Section
            _buildTrackingSection(),

            // Coach Tools Section (only for coaches)
            if (_isCoach) ...[
              const SizedBox(height: AppTheme.spacing32),
              _buildCoachSection(),
            ],

            const SizedBox(height: AppTheme.spacing32),

            // Integrations Section
            _buildIntegrationsSection(),

            const SizedBox(height: AppTheme.spacing32),

            // Notifications Section
            _buildNotificationsSection(),

            const SizedBox(height: AppTheme.spacing32),

            // Support Section
            _buildSupportSection(),

            const SizedBox(height: AppTheme.spacing80),
          ],
        ),
      ),
    );
  }

  Widget _buildAppearanceSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Appearance'),
        const SizedBox(height: AppTheme.spacing16),
        Consumer<ThemeProvider>(
          builder: (context, themeProvider, _) {
            final isDarkMode = themeProvider.isDarkMode;
            return InfoCard(
              padding: const EdgeInsets.all(AppTheme.spacing16),
              child: Column(
                children: [
                  _buildSwitchTile(
                    leading: Icon(isDarkMode ? Icons.dark_mode : Icons.light_mode),
                    title: 'Dark Mode',
                    subtitle: 'Use dark theme',
                    value: isDarkMode,
                    onChanged: (value) async {
                      await themeProvider.setThemeMode(
                        value ? ThemeMode.dark : ThemeMode.light,
                      );
                      // Save to user settings as well
                      final user = SupabaseService.client.auth.currentUser;
                      if (user != null) {
                        await _saveSetting('theme', value ? 'dark' : 'light');
                      }
                    },
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildAccountSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Account & Profile'),
        const SizedBox(height: AppTheme.spacing16),
        InfoCard(
          padding: const EdgeInsets.all(AppTheme.spacing16),
          child: Column(
            children: [
              _buildListTile(
                leading: const Icon(Icons.person),
                title: 'Profile',
                subtitle: _userName ?? 'Not set',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const ProfileScreen(),
                    ),
                  );
                },
              ),
              const Divider(),
              _buildListTile(
                leading: const Icon(Icons.email),
                title: 'Email',
                subtitle: _userEmail ?? 'Not set',
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Email change coming soon'),
                    ),
                  );
                },
              ),
              const Divider(),
              _buildListTile(
                leading: const Icon(Icons.lock),
                title: 'Change Password',
                onTap: () {
                  _handlePasswordReset();
                },
              ),
              const Divider(),
              _buildListTile(
                leading: const Icon(Icons.delete, color: AppTheme.error),
                title: 'Delete Account',
                titleStyle: const TextStyle(color: AppTheme.error),
                onTap: () {
                  _handleDeleteAccount();
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPrivacySection() {
    final activityVisibility = _getSetting<String>('privacy.activityVisibility', 'coach') ?? 'coach';
    final shareTracks = _getSetting<bool>('privacy.shareSessionTracks', true) ?? true;
    final shareHR = _getSetting<bool>('privacy.shareHeartRate', false) ?? false;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Privacy & Sharing'),
        const SizedBox(height: AppTheme.spacing16),
        InfoCard(
          padding: const EdgeInsets.all(AppTheme.spacing16),
          child: Column(
            children: [
              _buildListTile(
                leading: const Icon(Icons.visibility),
                title: 'Activity Visibility',
                subtitle: _formatActivityVisibility(activityVisibility),
                onTap: () {
                  _showActivityVisibilityDialog(activityVisibility);
                },
              ),
              const Divider(),
              _buildSwitchTile(
                leading: const Icon(Icons.share_location),
                title: 'Share Session Tracks with Coach',
                subtitle: 'Allow coach to view your GPS tracks',
                value: shareTracks,
                onChanged: (value) {
                  _saveSetting('privacy.shareSessionTracks', value);
                },
              ),
              const Divider(),
              _buildSwitchTile(
                leading: const Icon(Icons.favorite),
                title: 'Share Heart Rate Data',
                subtitle: 'Include HR in shared activities',
                value: shareHR,
                onChanged: (value) {
                  _saveSetting('privacy.shareHeartRate', value);
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDevicesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Devices & Permissions'),
        const SizedBox(height: AppTheme.spacing16),
        InfoCard(
          padding: const EdgeInsets.all(AppTheme.spacing16),
          child: Column(
            children: [
              _buildListTile(
                leading: const Icon(Icons.location_on),
                title: 'Location Permission',
                subtitle: 'Required for GPS tracking',
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  _openAppSettings();
                },
              ),
              const Divider(),
              _buildListTile(
                leading: const Icon(Icons.settings_system_daydream),
                title: 'Background Tracking',
                subtitle: 'Keep tracking when app is in background',
                trailing: (_getSetting<bool>('devices.backgroundTracking', true) ?? true)
                    ? const Icon(Icons.check, color: AppTheme.success)
                    : const Icon(Icons.close, color: AppTheme.error),
                onTap: () {
                  final current = _getSetting<bool>('devices.backgroundTracking', true) ?? true;
                  _saveSetting('devices.backgroundTracking', !current);
                  _loadData();
                },
              ),
              const Divider(),
              _buildSwitchTile(
                leading: const Icon(Icons.data_usage),
                title: 'Low Data Mode',
                subtitle: 'Reduce data usage during tracking',
                value: _getSetting<bool>('devices.lowDataMode', false) ?? false,
                onChanged: (value) {
                  _saveSetting('devices.lowDataMode', value);
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTrackingSection() {
    final speedUnit = _getSetting<String>('tracking.speedUnit', 'knots') ?? 'knots';
    final distanceUnit = _getSetting<String>('tracking.distanceUnit', 'km') ?? 'km';
    final windUnit = _getSetting<String>('tracking.windUnit', 'kn') ?? 'kn';
    final gpsSampleRate = _getSetting<int>('tracking.gpsSampleRate', 2) ?? 2;
    final smoothing = _getSetting<String>('tracking.smoothing', 'low') ?? 'low';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Tracking & Data Preferences'),
        const SizedBox(height: AppTheme.spacing16),
        InfoCard(
          padding: const EdgeInsets.all(AppTheme.spacing16),
          child: Column(
            children: [
              _buildListTile(
                leading: const Icon(Icons.speed),
                title: 'Speed Unit',
                subtitle: speedUnit == 'knots' ? 'Knots' : 'km/h',
                onTap: () {
                  _showSpeedUnitDialog(speedUnit);
                },
              ),
              const Divider(),
              _buildListTile(
                leading: const Icon(Icons.straighten),
                title: 'Distance Unit',
                subtitle: distanceUnit == 'km' ? 'Kilometers' : 'Nautical Miles',
                onTap: () {
                  _showDistanceUnitDialog(distanceUnit);
                },
              ),
              const Divider(),
              _buildListTile(
                leading: const Icon(Icons.air),
                title: 'Wind Unit',
                subtitle: windUnit == 'kn' ? 'Knots' : 'm/s',
                onTap: () {
                  _showWindUnitDialog(windUnit);
                },
              ),
              const Divider(),
              _buildListTile(
                leading: const Icon(Icons.gps_fixed),
                title: 'GPS Sample Rate',
                subtitle: '${gpsSampleRate}s',
                onTap: () {
                  _showGPSSampleRateDialog(gpsSampleRate);
                },
              ),
              const Divider(),
              _buildListTile(
                leading: const Icon(Icons.tune),
                title: 'Data Smoothing',
                subtitle: _formatSmoothing(smoothing),
                onTap: () {
                  _showSmoothingDialog(smoothing);
                },
              ),
              const Divider(),
              _buildSwitchTile(
                leading: const Icon(Icons.pause_circle),
                title: 'Auto-Pause',
                subtitle: 'Pause when speed is below threshold',
                value: _getSetting<bool>('tracking.autoPause', true) ?? true,
                onChanged: (value) {
                  _saveSetting('tracking.autoPause', value);
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCoachSection() {
    final sessionSharing = _getSetting<String>('coach.sessionSharing', 'invite_only') ?? 'invite_only';
    final showRoster = _getSetting<bool>('coach.showLiveRoster', true) ?? true;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Coach Tools'),
        const SizedBox(height: AppTheme.spacing16),
        InfoCard(
          padding: const EdgeInsets.all(AppTheme.spacing16),
          child: Column(
            children: [
              _buildListTile(
                leading: const Icon(Icons.share),
                title: 'Session Sharing',
                subtitle: _formatSessionSharing(sessionSharing),
                onTap: () {
                  _showSessionSharingDialog(sessionSharing);
                },
              ),
              const Divider(),
              _buildSwitchTile(
                leading: const Icon(Icons.people),
                title: 'Show Live Roster',
                subtitle: 'Display all athletes on map',
                value: showRoster,
                onChanged: (value) {
                  _saveSetting('coach.showLiveRoster', value);
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildIntegrationsSection() {
    final stravaConnected = _getSetting<bool>('integrations.stravaConnected', false) ?? false;
    final stravaAutoSync = _getSetting<bool>('integrations.stravaAutoSync', false) ?? false;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Integrations'),
        const SizedBox(height: AppTheme.spacing16),
        InfoCard(
          padding: const EdgeInsets.all(AppTheme.spacing16),
          child: Column(
            children: [
              _buildListTile(
                leading: const Icon(Icons.fitness_center),
                title: 'Strava',
                subtitle: stravaConnected ? 'Connected' : 'Not connected',
                trailing: stravaConnected
                    ? const Icon(Icons.check_circle, color: AppTheme.success)
                    : null,
                onTap: () {
                  _handleStravaConnection(stravaConnected);
                },
              ),
              if (stravaConnected) ...[
                const Divider(),
                _buildSwitchTile(
                  leading: const Icon(Icons.sync),
                  title: 'Auto-Sync Activities',
                  subtitle: 'Automatically sync activities to Strava',
                  value: stravaAutoSync,
                  onChanged: (value) {
                    _saveSetting('integrations.stravaAutoSync', value);
                  },
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildNotificationsSection() {
    final sessionStarted = _getSetting<bool>('notifications.sessionStarted', true) ?? true;
    final sessionInvited = _getSetting<bool>('notifications.sessionInvited', true) ?? true;
    final sessionEnded = _getSetting<bool>('notifications.sessionEnded', true) ?? true;
    final coachMessage = _getSetting<bool>('notifications.coachMessage', true) ?? true;
    final weeklySummary = _getSetting<bool>('notifications.weeklySummary', true) ?? true;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Notifications'),
        const SizedBox(height: AppTheme.spacing16),
        InfoCard(
          padding: const EdgeInsets.all(AppTheme.spacing16),
          child: Column(
            children: [
              _buildSwitchTile(
                leading: const Icon(Icons.play_arrow),
                title: 'Session Started',
                subtitle: 'When coach starts a session',
                value: sessionStarted,
                onChanged: (value) {
                  _saveSetting('notifications.sessionStarted', value);
                },
              ),
              const Divider(),
              _buildSwitchTile(
                leading: const Icon(Icons.person_add),
                title: 'Session Invitation',
                subtitle: 'When you\'re invited to a session',
                value: sessionInvited,
                onChanged: (value) {
                  _saveSetting('notifications.sessionInvited', value);
                },
              ),
              const Divider(),
              _buildSwitchTile(
                leading: const Icon(Icons.stop),
                title: 'Session Ended',
                subtitle: 'When a session ends',
                value: sessionEnded,
                onChanged: (value) {
                  _saveSetting('notifications.sessionEnded', value);
                },
              ),
              const Divider(),
              _buildSwitchTile(
                leading: const Icon(Icons.message),
                title: 'Coach Messages',
                subtitle: 'New messages from coach',
                value: coachMessage,
                onChanged: (value) {
                  _saveSetting('notifications.coachMessage', value);
                },
              ),
              const Divider(),
              _buildSwitchTile(
                leading: const Icon(Icons.calendar_view_week),
                title: 'Weekly Summary',
                subtitle: 'Weekly activity summary',
                value: weeklySummary,
                onChanged: (value) {
                  _saveSetting('notifications.weeklySummary', value);
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSupportSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Support'),
        const SizedBox(height: AppTheme.spacing16),
        InfoCard(
          padding: const EdgeInsets.all(AppTheme.spacing16),
          child: Column(
            children: [
              _buildListTile(
                leading: const Icon(Icons.bug_report),
                title: 'Report a Bug',
                onTap: () {
                  _handleReportBug();
                },
              ),
              const Divider(),
              _buildListTile(
                leading: const Icon(Icons.help),
                title: 'Help & FAQ',
                onTap: () {
                  _handleHelp();
                },
              ),
              const Divider(),
              _buildListTile(
                leading: const Icon(Icons.info),
                title: 'App Version',
                subtitle: _appVersion != null
                    ? 'Version $_appVersion (Build $_buildNumber)'
                    : 'Unknown',
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildListTile({
    required Widget leading,
    required String title,
    String? subtitle,
    Widget? trailing,
    VoidCallback? onTap,
    TextStyle? titleStyle,
  }) {
    return ListTile(
      leading: leading,
      title: Text(title, style: titleStyle),
      subtitle: subtitle != null ? Text(subtitle) : null,
      trailing: trailing ?? (onTap != null ? const Icon(Icons.chevron_right) : null),
      onTap: onTap,
      contentPadding: EdgeInsets.zero,
    );
  }

  Widget _buildSwitchTile({
    required Widget leading,
    required String title,
    String? subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return ListTile(
      leading: leading,
      title: Text(title),
      subtitle: subtitle != null ? Text(subtitle) : null,
      trailing: Switch(
        value: value,
        onChanged: onChanged,
        activeTrackColor: AppTheme.accentTeal,
      ),
      contentPadding: EdgeInsets.zero,
    );
  }

  String _formatActivityVisibility(String value) {
    switch (value) {
      case 'private':
        return 'Private';
      case 'coach':
        return 'Coach Only';
      case 'team':
        return 'Team';
      case 'public':
        return 'Public';
      default:
        return 'Coach Only';
    }
  }

  String _formatSmoothing(String value) {
    switch (value) {
      case 'none':
        return 'None';
      case 'low':
        return 'Low';
      case 'medium':
        return 'Medium';
      default:
        return 'Low';
    }
  }

  String _formatSessionSharing(String value) {
    switch (value) {
      case 'invite_only':
        return 'Invite Only';
      case 'link':
        return 'Link Sharing';
      case 'team':
        return 'Team';
      default:
        return 'Invite Only';
    }
  }

  void _showActivityVisibilityDialog(String current) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Activity Visibility'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RadioListTile<String>(
              title: const Text('Private'),
              value: 'private',
              groupValue: current,
              onChanged: (value) {
                Navigator.pop(context);
                if (value != null) _saveSetting('privacy.activityVisibility', value);
              },
            ),
            RadioListTile<String>(
              title: const Text('Coach Only'),
              value: 'coach',
              groupValue: current,
              onChanged: (value) {
                Navigator.pop(context);
                if (value != null) _saveSetting('privacy.activityVisibility', value);
              },
            ),
            RadioListTile<String>(
              title: const Text('Team'),
              value: 'team',
              groupValue: current,
              onChanged: (value) {
                Navigator.pop(context);
                if (value != null) _saveSetting('privacy.activityVisibility', value);
              },
            ),
            RadioListTile<String>(
              title: const Text('Public'),
              value: 'public',
              groupValue: current,
              onChanged: (value) {
                Navigator.pop(context);
                if (value != null) _saveSetting('privacy.activityVisibility', value);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showSpeedUnitDialog(String current) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Speed Unit'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RadioListTile<String>(
              title: const Text('Knots'),
              value: 'knots',
              groupValue: current,
              onChanged: (value) {
                Navigator.pop(context);
                if (value != null) _saveSetting('tracking.speedUnit', value);
              },
            ),
            RadioListTile<String>(
              title: const Text('km/h'),
              value: 'kmh',
              groupValue: current,
              onChanged: (value) {
                Navigator.pop(context);
                if (value != null) _saveSetting('tracking.speedUnit', value);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showDistanceUnitDialog(String current) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Distance Unit'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RadioListTile<String>(
              title: const Text('Kilometers'),
              value: 'km',
              groupValue: current,
              onChanged: (value) {
                Navigator.pop(context);
                if (value != null) _saveSetting('tracking.distanceUnit', value);
              },
            ),
            RadioListTile<String>(
              title: const Text('Nautical Miles'),
              value: 'nm',
              groupValue: current,
              onChanged: (value) {
                Navigator.pop(context);
                if (value != null) _saveSetting('tracking.distanceUnit', value);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showWindUnitDialog(String current) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Wind Unit'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RadioListTile<String>(
              title: const Text('Knots'),
              value: 'kn',
              groupValue: current,
              onChanged: (value) {
                Navigator.pop(context);
                if (value != null) _saveSetting('tracking.windUnit', value);
              },
            ),
            RadioListTile<String>(
              title: const Text('m/s'),
              value: 'ms',
              groupValue: current,
              onChanged: (value) {
                Navigator.pop(context);
                if (value != null) _saveSetting('tracking.windUnit', value);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showGPSSampleRateDialog(int current) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('GPS Sample Rate'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [1, 2, 5].map((rate) {
            return RadioListTile<int>(
              title: Text('${rate}s'),
              value: rate,
              groupValue: current,
              onChanged: (value) {
                Navigator.pop(context);
                if (value != null) _saveSetting('tracking.gpsSampleRate', value);
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  void _showSmoothingDialog(String current) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Data Smoothing'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RadioListTile<String>(
              title: const Text('None'),
              value: 'none',
              groupValue: current,
              onChanged: (value) {
                Navigator.pop(context);
                if (value != null) _saveSetting('tracking.smoothing', value);
              },
            ),
            RadioListTile<String>(
              title: const Text('Low'),
              value: 'low',
              groupValue: current,
              onChanged: (value) {
                Navigator.pop(context);
                if (value != null) _saveSetting('tracking.smoothing', value);
              },
            ),
            RadioListTile<String>(
              title: const Text('Medium'),
              value: 'medium',
              groupValue: current,
              onChanged: (value) {
                Navigator.pop(context);
                if (value != null) _saveSetting('tracking.smoothing', value);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showSessionSharingDialog(String current) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Session Sharing'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RadioListTile<String>(
              title: const Text('Invite Only'),
              value: 'invite_only',
              groupValue: current,
              onChanged: (value) {
                Navigator.pop(context);
                if (value != null) _saveSetting('coach.sessionSharing', value);
              },
            ),
            RadioListTile<String>(
              title: const Text('Link Sharing'),
              value: 'link',
              groupValue: current,
              onChanged: (value) {
                Navigator.pop(context);
                if (value != null) _saveSetting('coach.sessionSharing', value);
              },
            ),
            RadioListTile<String>(
              title: const Text('Team'),
              value: 'team',
              groupValue: current,
              onChanged: (value) {
                Navigator.pop(context);
                if (value != null) _saveSetting('coach.sessionSharing', value);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handlePasswordReset() async {
    final email = _userEmail;
    if (email == null) return;

    try {
      await SupabaseService.client.auth.resetPasswordForEmail(email);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Password reset email sent'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<void> _handleDeleteAccount() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Account'),
        content: const Text(
          'Are you sure? This action cannot be undone. All your data will be permanently deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppTheme.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Account deletion coming soon. Please contact support.'),
        ),
      );
    }
  }

  Future<void> _handleStravaConnection(bool connected) async {
    if (connected) {
      // Disconnect
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Disconnect Strava'),
          content: const Text('Are you sure you want to disconnect Strava?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Disconnect'),
            ),
          ],
        ),
      );

      if (confirmed == true) {
        await _saveSetting('integrations.stravaConnected', false);
        await _saveSetting('integrations.stravaAutoSync', false);
      }
    } else {
      // Connect
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Strava connection coming soon'),
        ),
      );
    }
  }

  Future<void> _openAppSettings() async {
    if (Platform.isIOS) {
      final url = Uri.parse('app-settings:');
      if (await canLaunchUrl(url)) {
        await launchUrl(url);
      }
    } else if (Platform.isAndroid) {
      final url = Uri.parse('package:com.eventyr.eventyrMobile');
      if (await canLaunchUrl(url)) {
        await launchUrl(url);
      }
    }
  }

  Future<void> _handleReportBug() async {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Bug reporting coming soon'),
      ),
    );
  }

  Future<void> _handleHelp() async {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Help & FAQ coming soon'),
      ),
    );
  }
}

