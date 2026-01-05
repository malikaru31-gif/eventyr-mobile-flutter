import 'package:flutter/material.dart';
import '../../services/supabase_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_scaffold.dart';
import '../../widgets/info_card.dart';
import '../../widgets/status_chip.dart';
import '../../models/session.dart' as models;
import 'create_session_screen.dart';
import 'live_session_screen.dart';
import '../training/record_training_screen.dart';
import '../coach/coach_dashboard_screen.dart';
import '../profile/profile_screen.dart';
import '../settings/settings_screen.dart';

class SessionsScreen extends StatefulWidget {
  const SessionsScreen({super.key});

  @override
  State<SessionsScreen> createState() => _SessionsScreenState();
}

class _SessionsScreenState extends State<SessionsScreen> {
  List<models.Session> _sessions = [];
  bool _isLoading = true;
  bool _isCoach = false;

  @override
  void initState() {
    super.initState();
    _loadProfileAndSessions();
  }

  Future<void> _loadProfileAndSessions() async {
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

      if (profileResponse != null) {
        setState(() {
          _isCoach = profileResponse['is_coach'] ?? false;
        });
      }

      // Load sessions
      if (_isCoach) {
        // Coach: Load their sessions
        final sessionsResponse = await SupabaseService.client
            .from('sessions')
            .select('*')
            .eq('coach_user_id', user.id)
            .order('created_at', ascending: false)
            .limit(50);

        setState(() {
          _sessions = (sessionsResponse as List)
              .map((json) => models.Session.fromJson(json))
              .toList();
        });
      } else {
        // Athlete: Load sessions they're participating in
        final participantsResponse = await SupabaseService.client
            .from('session_participants')
            .select('session_id, sessions(*)')
            .eq('user_id', user.id)
            .order('joined_at', ascending: false)
            .limit(50);

        setState(() {
          _sessions = (participantsResponse as List)
              .map((item) {
                final sessionData = item['sessions'];
                if (sessionData != null) {
                  return models.Session.fromJson(sessionData);
                }
                return null;
              })
              .whereType<models.Session>()
              .toList();
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading sessions: $e')),
        );
      }
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _handleLogout() async {
    await SupabaseService.client.auth.signOut();
    // Navigation handled by AuthWrapper
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: _isCoach ? 'My Sessions' : 'Sessions',
      subtitle: _sessions.isEmpty
          ? null
          : '${_sessions.length} ${_sessions.length == 1 ? 'session' : 'sessions'}',
      actions: [
        IconButton(
          icon: const Icon(Icons.person),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const ProfileScreen(),
              ),
            );
          },
          tooltip: 'Profile',
        ),
        IconButton(
          icon: const Icon(Icons.settings),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const SettingsScreen(),
              ),
            );
          },
          tooltip: 'Settings',
        ),
      ],
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadProfileAndSessions,
              color: AppTheme.accentTeal,
              child: _sessions.isEmpty
                  ? _buildEmptyState()
                  : CustomScrollView(
                      slivers: [
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.all(AppTheme.spacing16),
                            child: _buildQuickActions(),
                          ),
                        ),
                        SliverPadding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppTheme.spacing16,
                          ),
                          sliver: SliverList(
                            delegate: SliverChildBuilderDelegate(
                              (context, index) {
                                final session = _sessions[index];
                                return Padding(
                                  padding: const EdgeInsets.only(
                                    bottom: AppTheme.spacing12,
                                  ),
                                  child: _buildSessionCard(session),
                                );
                              },
                              childCount: _sessions.length,
                            ),
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: SizedBox(height: AppTheme.spacing80),
                        ),
                      ],
                    ),
            ),
      floatingActionButton: _buildFloatingActionButton(),
      bottomNavigationBar: _isCoach
          ? BottomNavigationBar(
              items: const [
                BottomNavigationBarItem(
                  icon: Icon(Icons.dashboard_outlined),
                  activeIcon: Icon(Icons.dashboard),
                  label: 'Sessions',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.people_outline),
                  activeIcon: Icon(Icons.people),
                  label: 'Athletes',
                ),
              ],
              currentIndex: 0,
              onTap: (index) {
                if (index == 1) {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const CoachDashboardScreen(),
                    ),
                  );
                }
              },
            )
          : null,
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.sailing,
            size: 80,
            color: AppTheme.textTertiary,
          ),
          const SizedBox(height: AppTheme.spacing24),
          Text(
            'No sessions yet',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: AppTheme.spacing8),
          Text(
            _isCoach
                ? 'Create your first session to get started'
                : 'Join a session or record your training',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppTheme.textSecondary,
                ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppTheme.spacing32),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppTheme.spacing32),
            child: _buildPrimaryActionButton(),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions() {
    return Row(
      children: [
        Expanded(
          child: _buildPrimaryActionButton(),
        ),
      ],
    );
  }

  Widget _buildPrimaryActionButton() {
    if (_isCoach) {
      return ElevatedButton.icon(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const CreateSessionScreen(),
            ),
          );
          if (result != null) {
            _loadProfileAndSessions();
          }
        },
        icon: const Icon(Icons.add),
        label: const Text('New Session'),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.accentTeal,
          foregroundColor: Colors.black,
          padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.spacing20,
            vertical: AppTheme.spacing16,
          ),
        ),
      );
    } else {
      return ElevatedButton.icon(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const RecordTrainingScreen(),
            ),
          );
        },
        icon: const Icon(Icons.fiber_smart_record),
        label: const Text('Record Training'),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.accentTeal,
          foregroundColor: Colors.black,
          padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.spacing20,
            vertical: AppTheme.spacing16,
          ),
        ),
      );
    }
  }

  Widget _buildSessionCard(models.Session session) {
    final isLive = session.isLive;
    
    return InfoCard(
      onTap: () {
        if (isLive) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => LiveSessionScreen(
                sessionId: session.id,
              ),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Session detail coming soon'),
            ),
          );
        }
      },
      padding: const EdgeInsets.all(AppTheme.spacing16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  session.title ?? 'Untitled Session',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (isLive) const StatusChip(label: 'LIVE', isActive: true),
            ],
          ),
          const SizedBox(height: AppTheme.spacing12),
          Row(
            children: [
              Icon(
                isLive ? Icons.radio_button_checked : Icons.check_circle_outline,
                size: 16,
                color: isLive ? AppTheme.success : AppTheme.textTertiary,
              ),
              const SizedBox(width: AppTheme.spacing8),
              Text(
                isLive
                    ? 'Active now'
                    : 'Ended ${_formatDate(session.endAt ?? session.createdAt)}',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFloatingActionButton() {
    // Only show FAB if we have sessions (empty state shows button inline)
    if (_sessions.isEmpty) return const SizedBox.shrink();
    
    return FloatingActionButton.extended(
      onPressed: () {
        if (_isCoach) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const CreateSessionScreen(),
            ),
          ).then((result) {
            if (result != null) {
              _loadProfileAndSessions();
            }
          });
        } else {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const RecordTrainingScreen(),
            ),
          );
        }
      },
      icon: Icon(_isCoach ? Icons.add : Icons.fiber_smart_record),
      label: Text(_isCoach ? 'New Session' : 'Record'),
    );
  }

  String _formatDate(DateTime date) {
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
  }
}
