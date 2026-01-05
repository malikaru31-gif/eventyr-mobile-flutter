import 'package:flutter/material.dart';
import '../../services/supabase_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_scaffold.dart';
import '../../widgets/section_header.dart';
import '../../widgets/info_card.dart';
import '../../widgets/metric_card.dart';
import '../../widgets/quick_action_card.dart';
import '../../widgets/stat_tile.dart';
import '../sessions/sessions_screen.dart';
import 'athlete_plan_screen.dart';
import 'athlete_activity_screen.dart';
import 'athlete_chat_screen.dart';
import 'athlete_sessions_screen.dart';
import '../profile/profile_screen.dart';
import '../settings/settings_screen.dart';

class AthleteHomeScreen extends StatefulWidget {
  const AthleteHomeScreen({super.key});

  @override
  State<AthleteHomeScreen> createState() => _AthleteHomeScreenState();
}

class _AthleteHomeScreenState extends State<AthleteHomeScreen> {
  bool _isLoading = true;
  String? _userName;
  Map<String, dynamic> _weeklyStats = {};
  List<Map<String, dynamic>> _recentActivities = [];

  @override
  void initState() {
    super.initState();
    _loadData();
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
          .select('full_name')
          .eq('user_id', user.id)
          .maybeSingle();

      setState(() {
        _userName = profileResponse?['full_name'] ?? user.email?.split('@')[0];
      });

      // Load weekly stats (last 7 days)
      final weekAgo = DateTime.now().subtract(const Duration(days: 7));
      
      final activitiesResponse = await SupabaseService.client
          .from('activities')
          .select('*')
          .eq('user_id', user.id)
          .gte('start_at', weekAgo.toIso8601String())
          .order('start_at', ascending: false);

      final activities = (activitiesResponse as List).cast<Map<String, dynamic>>();
      
      double totalDistance = 0;
      int totalDuration = 0;
      int sessionCount = 0;

      for (final activity in activities) {
        totalDistance += ((activity['distance_m'] ?? 0) as num) / 1000.0; // Convert to km
        totalDuration += (activity['moving_time'] ?? 0) as int;
        sessionCount++;
      }

      setState(() {
        _weeklyStats = {
          'distance': totalDistance,
          'duration': totalDuration,
          'sessions': sessionCount,
        };
        _recentActivities = activities.take(3).toList();
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  String _formatDuration(int seconds) {
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    if (hours > 0) {
      return '${hours}h ${minutes}m';
    }
    return '${minutes}m';
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: _userName != null ? 'Welcome, ${_userName!.split(' ').first}' : 'Home',
      subtitle: 'This Week',
      actions: [
        IconButton(
          icon: const Icon(Icons.person),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const ProfileScreen()),
            );
          },
          tooltip: 'Profile',
        ),
        IconButton(
          icon: const Icon(Icons.settings),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const SettingsScreen()),
            );
          },
          tooltip: 'Settings',
        ),
      ],
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              color: AppTheme.accentTeal,
              child: ListView(
                padding: const EdgeInsets.all(AppTheme.spacing16),
                children: [
                  // Quick Actions
                  Row(
                    children: [
                      QuickActionCard(
                        title: 'Join Session',
                        icon: Icons.add_circle,
                        onTap: () {
                          // Navigate to sessions or show join dialog
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const AthleteSessionsScreen(),
                            ),
                          );
                        },
                        isPrimary: true,
                        backgroundColor: AppTheme.accentTeal,
                        iconColor: Colors.black,
                      ),
                      const SizedBox(width: AppTheme.spacing12),
                      QuickActionCard(
                        title: 'Sync Strava',
                        icon: Icons.sync,
                        onTap: () {
                          // Navigate to activity screen for Strava sync
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const AthleteActivityScreen(),
                            ),
                          );
                        },
                      ),
                    ],
                  ),

                  const SizedBox(height: AppTheme.spacing12),

                  Row(
                    children: [
                      QuickActionCard(
                        title: 'Training Plan',
                        icon: Icons.calendar_today,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const AthletePlanScreen(),
                            ),
                          );
                        },
                      ),
                      const SizedBox(width: AppTheme.spacing12),
                      QuickActionCard(
                        title: 'Message Coach',
                        icon: Icons.message,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const AthleteChatScreen(),
                            ),
                          );
                        },
                      ),
                    ],
                  ),

                  const SizedBox(height: AppTheme.spacing32),

                  // Weekly Summary
                  const SectionHeader(title: 'This Week'),
                  const SizedBox(height: AppTheme.spacing16),
                  Row(
                    children: [
                      Expanded(
                        child: MetricCard(
                          label: 'Distance',
                          value: _weeklyStats['distance']?.toStringAsFixed(1) ?? '0.0',
                          unit: 'km',
                          icon: Icons.straighten,
                        ),
                      ),
                      const SizedBox(width: AppTheme.spacing12),
                      Expanded(
                        child: MetricCard(
                          label: 'Time',
                          value: _formatDuration(_weeklyStats['duration'] ?? 0),
                          icon: Icons.timer,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTheme.spacing12),
                  MetricCard(
                    label: 'Sessions',
                    value: (_weeklyStats['sessions'] ?? 0).toString(),
                    icon: Icons.fitness_center,
                  ),

                  const SizedBox(height: AppTheme.spacing32),

                  // Recent Activity
                  const SectionHeader(title: 'Recent Activity'),
                  const SizedBox(height: AppTheme.spacing16),
                  if (_recentActivities.isEmpty)
                    InfoCard(
                      padding: const EdgeInsets.all(AppTheme.spacing32),
                      child: Center(
                        child: Column(
                          children: [
                            Icon(
                              Icons.fitness_center,
                              size: 48,
                              color: AppTheme.textTertiary,
                            ),
                            const SizedBox(height: AppTheme.spacing16),
                            Text(
                              'No activities yet',
                              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                    color: AppTheme.textSecondary,
                                  ),
                            ),
                            const SizedBox(height: AppTheme.spacing8),
                            Text(
                              'Start tracking to see your activities here',
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: AppTheme.textTertiary,
                                  ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    ..._recentActivities.map((activity) => Padding(
                          padding: const EdgeInsets.only(bottom: AppTheme.spacing12),
                          child: InfoCard(
                            onTap: () {
                              // Navigate to activity detail
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const AthleteActivityScreen(),
                                ),
                              );
                            },
                            padding: const EdgeInsets.all(AppTheme.spacing16),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(AppTheme.spacing12),
                                  decoration: BoxDecoration(
                                    color: AppTheme.accentTeal.withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
                                  ),
                                  child: const Icon(
                                    Icons.directions_run,
                                    color: AppTheme.accentTeal,
                                    size: 24,
                                  ),
                                ),
                                const SizedBox(width: AppTheme.spacing16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        activity['name'] ?? 'Activity',
                                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                              fontWeight: FontWeight.bold,
                                            ),
                                      ),
                                      const SizedBox(height: AppTheme.spacing4),
                                      Text(
                                        _formatDate(activity['start_at']),
                                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                              color: AppTheme.textSecondary,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    if (activity['distance_m'] != null)
                                      Text(
                                        '${((activity['distance_m'] as num) / 1000).toStringAsFixed(1)} km',
                                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                              fontWeight: FontWeight.bold,
                                            ),
                                      ),
                                    if (activity['moving_time'] != null)
                                      Text(
                                        _formatDuration(activity['moving_time']),
                                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                              color: AppTheme.textSecondary,
                                            ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        )),

                  const SizedBox(height: AppTheme.spacing80),
                ],
              ),
            ),
    );
  }

  String _formatDate(dynamic dateString) {
    if (dateString == null) return 'Unknown date';
    try {
      final date = DateTime.parse(dateString.toString());
      final now = DateTime.now();
      final difference = now.difference(date);

      if (difference.inDays == 0) {
        return 'Today';
      } else if (difference.inDays == 1) {
        return 'Yesterday';
      } else if (difference.inDays < 7) {
        return '${difference.inDays} days ago';
      } else {
        return '${date.day}/${date.month}/${date.year}';
      }
    } catch (e) {
      return 'Unknown date';
    }
  }
}

