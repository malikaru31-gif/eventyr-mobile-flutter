import 'package:flutter/material.dart';
import '../../services/supabase_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_scaffold.dart';
import '../../widgets/info_card.dart';
import '../../widgets/status_chip.dart';
import '../../models/session.dart' as models;
import '../sessions/create_session_screen.dart';
import '../sessions/live_session_screen.dart';
import '../sessions/session_replay_screen.dart';

class CoachSessionsScreen extends StatefulWidget {
  const CoachSessionsScreen({super.key});

  @override
  State<CoachSessionsScreen> createState() => _CoachSessionsScreenState();
}

class _CoachSessionsScreenState extends State<CoachSessionsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<models.Session> _liveSessions = [];
  List<models.Session> _pastSessions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadSessions();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadSessions() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final user = SupabaseService.client.auth.currentUser;
      if (user == null) return;

      final sessionsResponse = await SupabaseService.client
          .from('sessions')
          .select('*')
          .eq('coach_user_id', user.id)
          .order('created_at', ascending: false)
          .limit(100);

      final allSessions = (sessionsResponse as List)
          .map((json) => models.Session.fromJson(json))
          .toList();

      setState(() {
        _liveSessions = allSessions.where((s) => s.isLive).toList();
        _pastSessions = allSessions.where((s) => !s.isLive).toList();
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
      title: 'Sessions',
      bottom: TabBar(
        controller: _tabController,
        tabs: const [
          Tab(text: 'Live'),
          Tab(text: 'Past'),
        ],
        labelColor: AppTheme.accentTeal,
        unselectedLabelColor: AppTheme.textTertiary,
        indicatorColor: AppTheme.accentTeal,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildLiveTab(),
                _buildPastTab(),
              ],
            ),
    );
  }

  Widget _buildLiveTab() {
    if (_liveSessions.isEmpty) {
      return RefreshIndicator(
        onRefresh: _loadSessions,
        color: AppTheme.accentTeal,
        child: ListView(
          padding: const EdgeInsets.all(AppTheme.spacing16),
          children: [
            InfoCard(
              padding: const EdgeInsets.all(AppTheme.spacing32),
              child: Column(
                children: [
                  Icon(
                    Icons.sailing,
                    size: 64,
                    color: AppTheme.textTertiary,
                  ),
                  const SizedBox(height: AppTheme.spacing24),
                  Text(
                    'No live sessions',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: AppTheme.spacing8),
                  Text(
                    'Start a new session to begin tracking',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppTheme.textSecondary,
                        ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppTheme.spacing32),
                  ElevatedButton.icon(
                    onPressed: () async {
                      final result = await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const CreateSessionScreen(),
                        ),
                      );
                      if (result != null) {
                        _loadSessions();
                      }
                    },
                    icon: const Icon(Icons.add),
                    label: const Text('Start Live Session'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.accentTeal,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTheme.spacing24,
                        vertical: AppTheme.spacing16,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadSessions,
      color: AppTheme.accentTeal,
      child: ListView(
        padding: const EdgeInsets.all(AppTheme.spacing16),
        children: [
          ..._liveSessions.map((session) => Padding(
                padding: const EdgeInsets.only(bottom: AppTheme.spacing12),
                child: InfoCard(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => LiveSessionScreen(
                          sessionId: session.id,
                        ),
                      ),
                    );
                  },
                  padding: const EdgeInsets.all(AppTheme.spacing16),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    session.title ?? 'Untitled Session',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleLarge
                                        ?.copyWith(
                                          fontWeight: FontWeight.bold,
                                        ),
                                  ),
                                ),
                                const StatusChip(label: 'LIVE', isActive: true),
                              ],
                            ),
                            const SizedBox(height: AppTheme.spacing8),
                            Row(
                              children: [
                                Icon(
                                  Icons.radio_button_checked,
                                  size: 16,
                                  color: AppTheme.success,
                                ),
                                const SizedBox(width: AppTheme.spacing8),
                                Text(
                                  'Active now',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.copyWith(
                                        color: AppTheme.textSecondary,
                                      ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.chevron_right,
                        color: AppTheme.textTertiary,
                      ),
                    ],
                  ),
                ),
              )),
          const SizedBox(height: AppTheme.spacing80),
        ],
      ),
    );
  }

  Widget _buildPastTab() {
    if (_pastSessions.isEmpty) {
      return RefreshIndicator(
        onRefresh: _loadSessions,
        color: AppTheme.accentTeal,
        child: ListView(
          padding: const EdgeInsets.all(AppTheme.spacing16),
          children: [
            InfoCard(
              padding: const EdgeInsets.all(AppTheme.spacing32),
              child: Center(
                child: Column(
                  children: [
                    Icon(
                      Icons.history,
                      size: 64,
                      color: AppTheme.textTertiary,
                    ),
                    const SizedBox(height: AppTheme.spacing24),
                    Text(
                      'No past sessions',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadSessions,
      color: AppTheme.accentTeal,
      child: ListView(
        padding: const EdgeInsets.all(AppTheme.spacing16),
        children: [
          ..._pastSessions.map((session) => Padding(
                padding: const EdgeInsets.only(bottom: AppTheme.spacing12),
                child: InfoCard(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => SessionReplayScreen(
                          sessionId: session.id,
                        ),
                      ),
                    );
                  },
                  padding: const EdgeInsets.all(AppTheme.spacing16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        session.title ?? 'Untitled Session',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: AppTheme.spacing8),
                      Row(
                        children: [
                          Icon(
                            Icons.check_circle_outline,
                            size: 16,
                            color: AppTheme.textTertiary,
                          ),
                          const SizedBox(width: AppTheme.spacing8),
                          Text(
                            'Ended ${_formatDate(session.endAt ?? session.createdAt)}',
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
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

