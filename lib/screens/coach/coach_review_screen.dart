import 'package:flutter/material.dart';
import '../../services/supabase_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_scaffold.dart';
import '../../widgets/section_header.dart';
import '../../widgets/info_card.dart';
import 'coach_athletes_screen.dart';

class CoachReviewScreen extends StatefulWidget {
  const CoachReviewScreen({super.key});

  @override
  State<CoachReviewScreen> createState() => _CoachReviewScreenState();
}

class _CoachReviewScreenState extends State<CoachReviewScreen> {
  bool _isLoading = true;
  String? _selectedAthleteId;
  List<Map<String, dynamic>> _athletes = [];
  Map<String, List<Map<String, dynamic>>> _activitiesByAthlete = {};
  int _selectedRange = 30; // days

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

      // Load linked athletes
      final linksResponse = await SupabaseService.client
          .from('athlete_coach_links')
          .select('athlete_user_id')
          .eq('coach_user_id', user.id)
          .eq('status', 'active')
          .limit(50);

      final athleteIds = (linksResponse as List)
          .map((link) => link['athlete_user_id'] as String)
          .toList();

      // Load athlete profiles
      final athletes = <Map<String, dynamic>>[];
      for (final athleteId in athleteIds) {
        try {
          final profileResponse = await SupabaseService.client
              .from('profiles')
              .select('user_id, full_name')
              .eq('user_id', athleteId)
              .maybeSingle();

          if (profileResponse != null) {
            athletes.add(profileResponse);
          }
        } catch (e) {
          // Skip on error
        }
      }

      // Load activities for all athletes
      final cutoffDate =
          DateTime.now().subtract(Duration(days: _selectedRange));
      // Load activities for each athlete (batch to avoid complex queries)
      final allActivities = <Map<String, dynamic>>[];
      for (final athleteId in athleteIds) {
        try {
          final activitiesResponse = await SupabaseService.client
              .from('activities')
              .select('*')
              .eq('user_id', athleteId)
              .gte('start_at', cutoffDate.toIso8601String())
              .order('start_at', ascending: false)
              .limit(50);
          
          allActivities.addAll(
              (activitiesResponse as List).cast<Map<String, dynamic>>());
        } catch (e) {
          // Skip on error
        }
      }
      
      // Sort all activities by date
      allActivities.sort((a, b) {
        try {
          final dateA = DateTime.parse(a['start_at'].toString());
          final dateB = DateTime.parse(b['start_at'].toString());
          return dateB.compareTo(dateA);
        } catch (e) {
          return 0;
        }
      });
      
      final activities = allActivities.take(200).toList();

      // Group by athlete
      final grouped = <String, List<Map<String, dynamic>>>{};
      for (final activity in activities) {
        final userId = activity['user_id'] as String;
        if (!grouped.containsKey(userId)) {
          grouped[userId] = [];
        }
        grouped[userId]!.add(activity);
      }

      setState(() {
        _athletes = athletes;
        _activitiesByAthlete = grouped;
        if (_athletes.isNotEmpty && _selectedAthleteId == null) {
          _selectedAthleteId = _athletes.first['user_id'];
        }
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
      title: 'Review',
      body: Column(
        children: [
          // Athlete Selector
          if (_athletes.length > 1)
            Container(
              height: 60,
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.spacing16,
                vertical: AppTheme.spacing8,
              ),
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _athletes.length,
                itemBuilder: (context, index) {
                  final athlete = _athletes[index];
                  final isSelected = athlete['user_id'] == _selectedAthleteId;
                  return Padding(
                    padding: const EdgeInsets.only(right: AppTheme.spacing8),
                    child: FilterChip(
                      label: Text(athlete['full_name'] ?? 'Athlete'),
                      selected: isSelected,
                      onSelected: (selected) {
                        if (selected) {
                          setState(() {
                            _selectedAthleteId = athlete['user_id'];
                          });
                        }
                      },
                      selectedColor: AppTheme.accentTeal,
                      labelStyle: TextStyle(
                        color: isSelected ? Colors.black : AppTheme.textPrimary,
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  );
                },
              ),
            ),

          // Filters
          Padding(
            padding: const EdgeInsets.all(AppTheme.spacing16),
            child: Row(
              children: [
                _buildFilterChip('7 days', 7),
                const SizedBox(width: AppTheme.spacing8),
                _buildFilterChip('30 days', 30),
                const SizedBox(width: AppTheme.spacing8),
                _buildFilterChip('90 days', 90),
              ],
            ),
          ),

          // Activities Feed
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: _loadData,
                    color: AppTheme.accentTeal,
                    child: _selectedAthleteId == null ||
                            _activitiesByAthlete[_selectedAthleteId] == null ||
                            _activitiesByAthlete[_selectedAthleteId]!.isEmpty
                        ? _buildEmptyState()
                        : ListView(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppTheme.spacing16,
                            ),
                            children: [
                              const SectionHeader(
                                title: 'Activities',
                              ),
                              const SizedBox(height: AppTheme.spacing16),
                              ...(_activitiesByAthlete[_selectedAthleteId] ?? [])
                                  .map((activity) => Padding(
                                        padding: const EdgeInsets.only(
                                          bottom: AppTheme.spacing12,
                                        ),
                                        child: _buildActivityCard(activity),
                                      )),
                              const SizedBox(height: AppTheme.spacing80),
                            ],
                          ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, int days) {
    final isSelected = _selectedRange == days;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        if (selected) {
          setState(() {
            _selectedRange = days;
          });
          _loadData();
        }
      },
      selectedColor: AppTheme.accentTeal,
      labelStyle: TextStyle(
        color: isSelected ? Colors.black : AppTheme.textPrimary,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
    );
  }

  Widget _buildActivityCard(Map<String, dynamic> activity) {
    return InfoCard(
      onTap: () {
        _showActivityDetail(activity);
      },
      padding: const EdgeInsets.all(AppTheme.spacing16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  activity['name'] ?? 'Activity',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ),
              if (activity['sport_type'] != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.spacing8,
                    vertical: AppTheme.spacing4,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.accentTeal.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
                  ),
                  child: Text(
                    activity['sport_type'],
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppTheme.accentTeal,
                        ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppTheme.spacing8),
          Text(
            _formatDate(activity['start_at']),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppTheme.textSecondary,
                ),
          ),
          const SizedBox(height: AppTheme.spacing12),
          Row(
            children: [
              if (activity['distance_m'] != null) ...[
                _buildStat('Distance',
                    '${((activity['distance_m'] as num) / 1000).toStringAsFixed(1)} km'),
                const SizedBox(width: AppTheme.spacing16),
              ],
              if (activity['moving_time'] != null)
                _buildStat('Time', _formatDuration(activity['moving_time'])),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStat(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: AppTheme.textTertiary,
              ),
        ),
        const SizedBox(height: AppTheme.spacing4),
        Text(
          value,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacing32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.analytics_outlined,
              size: 64,
              color: AppTheme.textTertiary,
            ),
            const SizedBox(height: AppTheme.spacing24),
            Text(
              'No activities',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: AppTheme.spacing8),
            Text(
              'Athlete activities will appear here',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppTheme.textSecondary,
                  ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  void _showActivityDetail(Map<String, dynamic> activity) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.8,
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppTheme.radiusLarge),
          ),
        ),
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.only(top: AppTheme.spacing12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.textTertiary,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(AppTheme.spacing16),
                children: [
                  Text(
                    activity['name'] ?? 'Activity',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: AppTheme.spacing24),
                  const SectionHeader(title: 'Metrics'),
                  const SizedBox(height: AppTheme.spacing16),
                  // Metrics tiles would go here
                  const SizedBox(height: AppTheme.spacing24),
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Add note feature coming soon'),
                        ),
                      );
                    },
                    icon: const Icon(Icons.note_add),
                    label: const Text('Add Coach Note'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(dynamic dateString) {
    if (dateString == null) return 'Unknown';
    try {
      final date = DateTime.parse(dateString.toString());
      return '${date.day}/${date.month}/${date.year}';
    } catch (e) {
      return 'Unknown';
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
}

