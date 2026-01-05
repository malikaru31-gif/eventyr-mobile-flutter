import 'package:flutter/material.dart';
import '../../services/supabase_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_scaffold.dart';
import '../../widgets/section_header.dart';
import '../../widgets/info_card.dart';
import '../../widgets/metric_card.dart';
import 'coach_chat_screen.dart';

class CoachAthleteDetailScreen extends StatefulWidget {
  final String athleteId;
  final String? athleteName;

  const CoachAthleteDetailScreen({
    super.key,
    required this.athleteId,
    this.athleteName,
  });

  @override
  State<CoachAthleteDetailScreen> createState() =>
      _CoachAthleteDetailScreenState();
}

class _CoachAthleteDetailScreenState
    extends State<CoachAthleteDetailScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = true;
  Map<String, dynamic>? _athlete;
  List<Map<String, dynamic>> _activities = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Load athlete profile
      final profileResponse = await SupabaseService.client
          .from('profiles')
          .select('user_id, full_name, avatar_url')
          .eq('user_id', widget.athleteId)
          .maybeSingle();

      // Load activities
      final activitiesResponse = await SupabaseService.client
          .from('activities')
          .select('*')
          .eq('user_id', widget.athleteId)
          .order('start_at', ascending: false)
          .limit(50);

      setState(() {
        _athlete = profileResponse as Map<String, dynamic>?;
        _activities = (activitiesResponse as List).cast<Map<String, dynamic>>();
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
      title: _athlete?['full_name'] ?? widget.athleteName ?? 'Athlete',
      bottom: TabBar(
        controller: _tabController,
        tabs: const [
          Tab(text: 'Overview'),
          Tab(text: 'Activity'),
          Tab(text: 'Planning'),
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
                _buildOverviewTab(),
                _buildActivityTab(),
                _buildPlanningTab(),
              ],
            ),
    );
  }

  Widget _buildOverviewTab() {
    // Calculate weekly stats
    final weekAgo = DateTime.now().subtract(const Duration(days: 7));
    final weekActivities = _activities
        .where((a) {
          try {
            final date = DateTime.parse(a['start_at']);
            return date.isAfter(weekAgo);
          } catch (e) {
            return false;
          }
        })
        .toList();

    double totalDistance = 0;
    int totalDuration = 0;
    for (final activity in weekActivities) {
      totalDistance += ((activity['distance_m'] ?? 0) as num) / 1000.0;
      totalDuration += (activity['moving_time'] ?? 0) as int;
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      color: AppTheme.accentTeal,
      child: ListView(
        padding: const EdgeInsets.all(AppTheme.spacing16),
        children: [
          // Athlete Header
          InfoCard(
            padding: const EdgeInsets.all(AppTheme.spacing24),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 40,
                  backgroundColor: AppTheme.accentTeal,
                  backgroundImage: _athlete?['avatar_url'] != null
                      ? NetworkImage(_athlete!['avatar_url'])
                      : null,
                  child: _athlete?['avatar_url'] == null
                      ? Text(
                          (_athlete?['full_name'] ?? 'A')[0].toUpperCase(),
                          style: const TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                            color: Colors.black,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: AppTheme.spacing16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _athlete?['full_name'] ?? 'Athlete',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: AppTheme.spacing8),
                      OutlinedButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const CoachChatScreen(),
                            ),
                          );
                        },
                        icon: const Icon(Icons.message),
                        label: const Text('Message'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: AppTheme.spacing32),

          // Weekly Stats
          const SectionHeader(title: 'This Week'),
          const SizedBox(height: AppTheme.spacing16),
          Row(
            children: [
              Expanded(
                child: MetricCard(
                  label: 'Distance',
                  value: totalDistance.toStringAsFixed(1),
                  unit: 'km',
                  icon: Icons.straighten,
                ),
              ),
              const SizedBox(width: AppTheme.spacing12),
              Expanded(
                child: MetricCard(
                  label: 'Time',
                  value: _formatDuration(totalDuration),
                  icon: Icons.timer,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spacing12),
          MetricCard(
            label: 'Activities',
            value: weekActivities.length.toString(),
            icon: Icons.fitness_center,
          ),

          const SizedBox(height: AppTheme.spacing32),

          // Progress Notes (placeholder)
          const SectionHeader(title: 'Progress Notes'),
          const SizedBox(height: AppTheme.spacing16),
          InfoCard(
            padding: const EdgeInsets.all(AppTheme.spacing16),
            child: Text(
              'No notes yet',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppTheme.textSecondary,
                  ),
            ),
          ),

          const SizedBox(height: AppTheme.spacing80),
        ],
      ),
    );
  }

  Widget _buildActivityTab() {
    return RefreshIndicator(
      onRefresh: _loadData,
      color: AppTheme.accentTeal,
      child: _activities.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(AppTheme.spacing32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.fitness_center,
                      size: 64,
                      color: AppTheme.textTertiary,
                    ),
                    const SizedBox(height: AppTheme.spacing24),
                    Text(
                      'No activities',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                  ],
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(AppTheme.spacing16),
              children: [
                ..._activities.map((activity) => Padding(
                      padding: const EdgeInsets.only(bottom: AppTheme.spacing12),
                      child: InfoCard(
                        onTap: () {
                          // Show activity detail
                        },
                        padding: const EdgeInsets.all(AppTheme.spacing16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              activity['name'] ?? 'Activity',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                            const SizedBox(height: AppTheme.spacing8),
                            if (activity['distance_m'] != null ||
                                activity['moving_time'] != null)
                              Row(
                                children: [
                                  if (activity['distance_m'] != null) ...[
                                    Text(
                                      '${((activity['distance_m'] as num) / 1000).toStringAsFixed(1)} km',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium,
                                    ),
                                    const SizedBox(width: AppTheme.spacing16),
                                  ],
                                  if (activity['moving_time'] != null)
                                    Text(
                                      _formatDuration(activity['moving_time']),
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
                    )),
                const SizedBox(height: AppTheme.spacing80),
              ],
            ),
    );
  }

  Widget _buildPlanningTab() {
    return RefreshIndicator(
      onRefresh: _loadData,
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
                    Icons.calendar_today,
                    size: 64,
                    color: AppTheme.textTertiary,
                  ),
                  const SizedBox(height: AppTheme.spacing24),
                  Text(
                    'No training plan',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: AppTheme.spacing8),
                  Text(
                    'Create a training plan for this athlete',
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

  String _formatDuration(int seconds) {
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    if (hours > 0) {
      return '${hours}h ${minutes}m';
    }
    return '${minutes}m';
  }
}

