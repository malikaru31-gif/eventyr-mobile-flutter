import 'package:flutter/material.dart';
import '../../services/supabase_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_scaffold.dart';
import '../../widgets/section_header.dart';
import '../../widgets/info_card.dart';

class AthleteActivityScreen extends StatefulWidget {
  const AthleteActivityScreen({super.key});

  @override
  State<AthleteActivityScreen> createState() => _AthleteActivityScreenState();
}

class _AthleteActivityScreenState extends State<AthleteActivityScreen> {
  bool _isLoading = true;
  bool _stravaConnected = false;
  bool _isSyncing = false;
  int _selectedRange = 30; // days
  List<Map<String, dynamic>> _activities = [];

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

      // Check Strava connection
      final stravaResponse = await SupabaseService.client
          .from('strava_connections')
          .select('user_id')
          .eq('user_id', user.id)
          .maybeSingle();

      setState(() {
        _stravaConnected = stravaResponse != null;
      });

      // Load activities
      final cutoffDate = DateTime.now().subtract(Duration(days: _selectedRange));
      final activitiesResponse = await SupabaseService.client
          .from('activities')
          .select('*')
          .eq('user_id', user.id)
          .gte('start_at', cutoffDate.toIso8601String())
          .order('start_at', ascending: false)
          .limit(100);

      setState(() {
        _activities = (activitiesResponse as List).cast<Map<String, dynamic>>();
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _syncStrava() async {
    if (!_stravaConnected) {
      // Navigate to settings or show connect dialog
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please connect Strava in Settings first'),
        ),
      );
      return;
    }

    setState(() {
      _isSyncing = true;
    });

    try {
      // TODO: Call Strava import API
      // For now, just simulate
      await Future.delayed(const Duration(seconds: 2));
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Strava sync coming soon - will use API endpoint'),
        ),
      );
      
      // Reload activities after sync
      await _loadData();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Sync failed: $e')),
      );
    } finally {
      setState(() {
        _isSyncing = false;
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

  String _formatDate(dynamic dateString) {
    if (dateString == null) return 'Unknown';
    try {
      final date = DateTime.parse(dateString.toString());
      return '${date.day}/${date.month}/${date.year}';
    } catch (e) {
      return 'Unknown';
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Activity',
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              color: AppTheme.accentTeal,
              child: ListView(
                padding: const EdgeInsets.all(AppTheme.spacing16),
                children: [
                  // Strava Connection Card
                  InfoCard(
                    padding: const EdgeInsets.all(AppTheme.spacing16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(AppTheme.spacing8),
                              decoration: BoxDecoration(
                                color: _stravaConnected
                                    ? AppTheme.success.withValues(alpha: 0.2)
                                    : AppTheme.textTertiary.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
                              ),
                              child: Icon(
                                Icons.fitness_center,
                                color: _stravaConnected
                                    ? AppTheme.success
                                    : AppTheme.textTertiary,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: AppTheme.spacing12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Strava',
                                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                          fontWeight: FontWeight.bold,
                                        ),
                                  ),
                                  Text(
                                    _stravaConnected
                                        ? 'Connected'
                                        : 'Not connected',
                                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                          color: _stravaConnected
                                              ? AppTheme.success
                                              : AppTheme.textSecondary,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppTheme.spacing16),
                        if (_stravaConnected) ...[
                          ElevatedButton.icon(
                            onPressed: _isSyncing ? null : _syncStrava,
                            icon: _isSyncing
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation<Color>(Colors.black),
                                    ),
                                  )
                                : const Icon(Icons.sync),
                            label: Text(_isSyncing ? 'Syncing...' : 'Sync Latest Activities'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.accentTeal,
                              foregroundColor: Colors.black,
                              minimumSize: const Size(double.infinity, 48),
                            ),
                          ),
                          const SizedBox(height: AppTheme.spacing8),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Re-authorize coming soon'),
                                      ),
                                    );
                                  },
                                  child: const Text('Re-authorize'),
                                ),
                              ),
                              const SizedBox(width: AppTheme.spacing12),
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Disconnect in Settings'),
                                      ),
                                    );
                                  },
                                  child: const Text('Disconnect'),
                                ),
                              ),
                            ],
                          ),
                        ] else
                          ElevatedButton.icon(
                            onPressed: () {
                              // Navigate to settings to connect Strava
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Connect Strava in Settings'),
                                ),
                              );
                            },
                            icon: const Icon(Icons.link),
                            label: const Text('Connect Strava'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.accentTeal,
                              foregroundColor: Colors.black,
                              minimumSize: const Size(double.infinity, 48),
                            ),
                          ),
                      ],
                    ),
                  ),

                  const SizedBox(height: AppTheme.spacing32),

                  // Filters
                  Row(
                    children: [
                      _buildFilterChip('7 days', 7),
                      const SizedBox(width: AppTheme.spacing8),
                      _buildFilterChip('30 days', 30),
                      const SizedBox(width: AppTheme.spacing8),
                      _buildFilterChip('90 days', 90),
                    ],
                  ),

                  const SizedBox(height: AppTheme.spacing32),

                  // Activities List
                  if (_activities.isEmpty)
                    InfoCard(
                      padding: const EdgeInsets.all(AppTheme.spacing32),
                      child: Center(
                        child: Column(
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
                            const SizedBox(height: AppTheme.spacing8),
                            Text(
                              'Sync with Strava or record activities to see them here',
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: AppTheme.textSecondary,
                                  ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    ..._activities.map((activity) => Padding(
                          padding: const EdgeInsets.only(bottom: AppTheme.spacing12),
                          child: InfoCard(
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
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium
                                            ?.copyWith(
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
                                          borderRadius:
                                              BorderRadius.circular(AppTheme.radiusSmall),
                                        ),
                                        child: Text(
                                          activity['sport_type'],
                                          style: Theme.of(context)
                                              .textTheme
                                              .labelSmall
                                              ?.copyWith(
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
                                      _buildActivityStat(
                                        'Distance',
                                        '${((activity['distance_m'] as num) / 1000).toStringAsFixed(1)} km',
                                      ),
                                      const SizedBox(width: AppTheme.spacing16),
                                    ],
                                    if (activity['moving_time'] != null)
                                      _buildActivityStat(
                                        'Time',
                                        _formatDuration(activity['moving_time']),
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

  Widget _buildActivityStat(String label, String value) {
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
                  const SectionHeader(title: 'Summary'),
                  const SizedBox(height: AppTheme.spacing16),
                  // Summary tiles would go here
                  Text(
                    'Distance, time, speed, HR stats would be displayed here',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppTheme.textSecondary,
                        ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

