import 'package:flutter/material.dart';
import '../../services/supabase_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_scaffold.dart';
import '../../widgets/section_header.dart';
import '../../widgets/info_card.dart';
import '../../widgets/status_chip.dart';
import '../../models/session.dart' as models;
import '../sessions/live_session_screen.dart';
import '../sessions/join_session_screen.dart';
import '../training/record_training_screen.dart';

class AthleteSessionsScreen extends StatefulWidget {
  const AthleteSessionsScreen({super.key});

  @override
  State<AthleteSessionsScreen> createState() => _AthleteSessionsScreenState();
}

class _AthleteSessionsScreenState extends State<AthleteSessionsScreen> with SingleTickerProviderStateMixin {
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

      final participantsResponse = await SupabaseService.client
          .from('session_participants')
          .select('session_id, sessions(*)')
          .eq('user_id', user.id)
          .order('joined_at', ascending: false)
          .limit(50);

      final allSessions = (participantsResponse as List)
          .map((item) {
            final sessionData = item['sessions'];
            if (sessionData != null) {
              return models.Session.fromJson(sessionData);
            }
            return null;
          })
          .whereType<models.Session>()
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
          Tab(text: 'Review'),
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
                _buildReviewTab(),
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
                    'Join a session or start your own training',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppTheme.textSecondary,
                        ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppTheme.spacing32),
                  ElevatedButton.icon(
                    onPressed: () {
                      // Navigate to join session screen
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const JoinSessionScreen(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.add),
                    label: const Text('Join Session'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.accentTeal,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTheme.spacing24,
                        vertical: AppTheme.spacing16,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppTheme.spacing12),
                  OutlinedButton.icon(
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
                    style: OutlinedButton.styleFrom(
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
                                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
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
                                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                        color: AppTheme.textSecondary,
                                      ),
                                ),
                              ],
                            ),
                          ],
                        ),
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

  Widget _buildReviewTab() {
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
                    const SizedBox(height: AppTheme.spacing8),
                    Text(
                      'Completed sessions will appear here',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppTheme.textSecondary,
                          ),
                      textAlign: TextAlign.center,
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
                    // Navigate to session detail/review
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Session review coming soon'),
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

  void _showJoinSessionDialog() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Join Session'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Session Code',
            hintText: 'Enter session code',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              // TODO: Implement join session by code
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Join by code coming soon'),
                ),
              );
            },
            child: const Text('Join'),
          ),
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

