import 'package:flutter/material.dart';
import '../../services/supabase_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_scaffold.dart';
import '../../widgets/section_header.dart';
import '../../widgets/info_card.dart';
import '../../widgets/metric_card.dart';
import '../../widgets/quick_action_card.dart';
import '../sessions/create_session_screen.dart';
import '../sessions/live_session_screen.dart';
import 'coach_athletes_screen.dart';
import 'coach_chat_screen.dart';
import '../profile/profile_screen.dart';
import '../settings/settings_screen.dart';

class CoachHomeScreen extends StatefulWidget {
  const CoachHomeScreen({super.key});

  @override
  State<CoachHomeScreen> createState() => _CoachHomeScreenState();
}

class _CoachHomeScreenState extends State<CoachHomeScreen> {
  bool _isLoading = true;
  String? _userName;
  Map<String, dynamic> _weeklyStats = {};
  List<Map<String, dynamic>> _athletes = [];
  List<Map<String, dynamic>> _pendingRequests = [];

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

      // Load weekly stats (sessions count, active athletes)
      final weekAgo = DateTime.now().subtract(const Duration(days: 7));
      
      final sessionsResponse = await SupabaseService.client
          .from('sessions')
          .select('id')
          .eq('coach_user_id', user.id)
          .gte('created_at', weekAgo.toIso8601String());

      final linksResponse = await SupabaseService.client
          .from('athlete_coach_links')
          .select('athlete_user_id, status')
          .eq('coach_user_id', user.id)
          .eq('status', 'active')
          .limit(50);

      final activeAthleteIds = (linksResponse as List)
          .map((link) => link['athlete_user_id'] as String)
          .toList();

      // Load top 5 athletes (batch lookup)
      final athletes = <Map<String, dynamic>>[];
      if (activeAthleteIds.isNotEmpty) {
        try {
          final top5Ids = activeAthleteIds.take(5).toList();
          final profilesResponse = await SupabaseService.client
              .from('profiles')
              .select('user_id, full_name')
              .inFilter('user_id', top5Ids);

          if (profilesResponse != null) {
            athletes.addAll((profilesResponse as List).cast<Map<String, dynamic>>());
          }
        } catch (e) {
          // Skip on error
        }
      }

      // Load pending requests
      final requestsResponse = await SupabaseService.client
          .from('athlete_coach_links')
          .select('athlete_user_id, status')
          .eq('coach_user_id', user.id)
          .eq('status', 'pending')
          .limit(10);

      final pendingIds = (requestsResponse as List)
          .map((link) => link['athlete_user_id'] as String)
          .toList();

      final requests = <Map<String, dynamic>>[];
      for (final athleteId in pendingIds) {
        try {
          final profileResponse = await SupabaseService.client
              .from('profiles')
              .select('user_id, full_name')
              .eq('user_id', athleteId)
              .maybeSingle();

          if (profileResponse != null) {
            requests.add(profileResponse);
          }
        } catch (e) {
          // Skip on error
        }
      }

      setState(() {
        _weeklyStats = {
          'sessions': (sessionsResponse as List).length,
          'activeAthletes': activeAthleteIds.length,
        };
        _athletes = athletes;
        _pendingRequests = requests;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Coach Dashboard',
      subtitle: 'Today',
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
                  // Primary Actions
                  Row(
                    children: [
                      Expanded(
                        child: QuickActionCard(
                          title: 'Start Live Session',
                          icon: Icons.play_circle,
                          onTap: () async {
                            final result = await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const CreateSessionScreen(),
                              ),
                            );
                            if (result != null) {
                              _loadData();
                            }
                          },
                          isPrimary: true,
                          backgroundColor: AppTheme.accentTeal,
                          iconColor: Colors.black,
                        ),
                      ),
                      const SizedBox(width: AppTheme.spacing12),
                      Expanded(
                        child: QuickActionCard(
                          title: 'Training Plan',
                          icon: Icons.calendar_today,
                          onTap: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Training plan coming soon'),
                              ),
                            );
                          },
                        ),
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
                          label: 'Sessions',
                          value: (_weeklyStats['sessions'] ?? 0).toString(),
                          icon: Icons.event,
                        ),
                      ),
                      const SizedBox(width: AppTheme.spacing12),
                      Expanded(
                        child: MetricCard(
                          label: 'Active Athletes',
                          value: (_weeklyStats['activeAthletes'] ?? 0).toString(),
                          icon: Icons.people,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: AppTheme.spacing32),

                  // Pending Requests
                  if (_pendingRequests.isNotEmpty) ...[
                    const SectionHeader(title: 'Pending Requests'),
                    const SizedBox(height: AppTheme.spacing16),
                    InfoCard(
                      padding: const EdgeInsets.all(AppTheme.spacing16),
                      child: Column(
                        children: [
                          ..._pendingRequests.map((request) => Padding(
                                padding: const EdgeInsets.only(
                                  bottom: AppTheme.spacing12,
                                ),
                                child: Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 20,
                                      backgroundColor: AppTheme.accentTeal,
                                      child: Text(
                                        (request['full_name'] ?? 'A')[0].toUpperCase(),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: Colors.black,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: AppTheme.spacing12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            request['full_name'] ?? 'Athlete',
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleSmall
                                                ?.copyWith(
                                                  fontWeight: FontWeight.bold,
                                                ),
                                          ),
                                          Text(
                                            'Wants to connect',
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall
                                                ?.copyWith(
                                                  color: AppTheme.textSecondary,
                                                ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: () {
                                        _handleRequest(request['user_id'], true);
                                      },
                                      child: const Text('Accept'),
                                    ),
                                    const SizedBox(width: AppTheme.spacing8),
                                    OutlinedButton(
                                      onPressed: () {
                                        _handleRequest(request['user_id'], false);
                                      },
                                      child: const Text('Decline'),
                                    ),
                                  ],
                                ),
                              )),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacing32),
                  ],

                  // Quick Roster
                  const SectionHeader(title: 'Quick Roster'),
                  const SizedBox(height: AppTheme.spacing16),
                  InfoCard(
                    onTap: () {
                      // Navigate to athletes screen
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const CoachAthletesScreen(),
                        ),
                      );
                    },
                    padding: const EdgeInsets.all(AppTheme.spacing16),
                    child: Column(
                      children: [
                        if (_athletes.isEmpty)
                          Padding(
                            padding: const EdgeInsets.all(AppTheme.spacing16),
                            child: Text(
                              'No athletes linked yet',
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: AppTheme.textSecondary,
                                  ),
                            ),
                          )
                        else
                          ..._athletes.map((athlete) => Padding(
                                padding: const EdgeInsets.only(
                                  bottom: AppTheme.spacing12,
                                ),
                                child: Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 20,
                                      backgroundColor: AppTheme.accentTeal,
                                      child: Text(
                                        (athlete['full_name'] ?? 'A')[0].toUpperCase(),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: Colors.black,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: AppTheme.spacing12),
                                    Expanded(
                                      child: Text(
                                        athlete['full_name'] ?? 'Athlete',
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.bold,
                                            ),
                                      ),
                                    ),
                                    Icon(
                                      Icons.chevron_right,
                                      color: AppTheme.textTertiary,
                                    ),
                                  ],
                                ),
                              )),
                        if (_athletes.length >= 5)
                          Padding(
                            padding: const EdgeInsets.only(top: AppTheme.spacing8),
                            child: Text(
                              'View all athletes →',
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: AppTheme.accentTeal,
                                  ),
                            ),
                          ),
                      ],
                    ),
                  ),

                  const SizedBox(height: AppTheme.spacing80),
                ],
              ),
            ),
    );
  }

  Future<void> _handleRequest(String athleteId, bool accept) async {
    try {
      final user = SupabaseService.client.auth.currentUser;
      if (user == null) return;

      final status = accept ? 'active' : 'declined';
      
      await SupabaseService.client
          .from('athlete_coach_links')
          .update({'status': status})
          .eq('coach_user_id', user.id)
          .eq('athlete_user_id', athleteId);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(accept ? 'Request accepted' : 'Request declined'),
        ),
      );

      _loadData();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }
}

