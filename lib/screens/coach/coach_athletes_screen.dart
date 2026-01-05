import 'package:flutter/material.dart';
import '../../services/supabase_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_scaffold.dart';
import '../../widgets/section_header.dart';
import '../../widgets/info_card.dart';
import 'coach_athlete_detail_screen.dart';

class CoachAthletesScreen extends StatefulWidget {
  const CoachAthletesScreen({super.key});

  @override
  State<CoachAthletesScreen> createState() => _CoachAthletesScreenState();
}

class _CoachAthletesScreenState extends State<CoachAthletesScreen> {
  int _selectedFilter = 0; // 0 = Active, 1 = Pending, 2 = Archived
  bool _isLoading = true;
  List<Map<String, dynamic>> _athletes = [];
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadAthletes();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadAthletes() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final user = SupabaseService.client.auth.currentUser;
      if (user == null) return;

      String status = 'active';
      if (_selectedFilter == 1) status = 'pending';
      if (_selectedFilter == 2) status = 'declined';

      final linksResponse = await SupabaseService.client
          .from('athlete_coach_links')
          .select('athlete_user_id, status')
          .eq('coach_user_id', user.id)
          .eq('status', status)
          .limit(100);

      final athleteIds = (linksResponse as List)
          .map((link) => link['athlete_user_id'] as String)
          .toList();

      final athletes = <Map<String, dynamic>>[];
      for (final athleteId in athleteIds) {
        try {
          final profileResponse = await SupabaseService.client
              .from('profiles')
              .select('user_id, full_name, avatar_url')
              .eq('user_id', athleteId)
              .maybeSingle();

          if (profileResponse != null) {
            athletes.add(profileResponse);
          }
        } catch (e) {
          // Skip on error
        }
      }

      setState(() {
        _athletes = athletes;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  List<Map<String, dynamic>> get _filteredAthletes {
    final query = _searchController.text.toLowerCase();
    if (query.isEmpty) return _athletes;
    return _athletes
        .where((athlete) =>
            (athlete['full_name'] ?? '').toLowerCase().contains(query))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Athletes',
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.all(AppTheme.spacing16),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search athletes...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                ),
              ),
              onChanged: (_) {
                setState(() {});
              },
            ),
          ),

          // Filter Chips
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppTheme.spacing16),
            child: Row(
              children: [
                _buildFilterChip('Active', 0),
                const SizedBox(width: AppTheme.spacing8),
                _buildFilterChip('Pending', 1),
                const SizedBox(width: AppTheme.spacing8),
                _buildFilterChip('Archived', 2),
              ],
            ),
          ),

          const SizedBox(height: AppTheme.spacing16),

          // Athletes List
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: _loadAthletes,
                    color: AppTheme.accentTeal,
                    child: _filteredAthletes.isEmpty
                        ? _buildEmptyState()
                        : ListView(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppTheme.spacing16,
                            ),
                            children: [
                              ..._filteredAthletes.map((athlete) => Padding(
                                    padding: const EdgeInsets.only(
                                      bottom: AppTheme.spacing12,
                                    ),
                                    child: _buildAthleteCard(athlete),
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

  Widget _buildFilterChip(String label, int index) {
    final isSelected = _selectedFilter == index;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        if (selected) {
          setState(() {
            _selectedFilter = index;
          });
          _loadAthletes();
        }
      },
      selectedColor: AppTheme.accentTeal,
      labelStyle: TextStyle(
        color: isSelected ? Colors.black : AppTheme.textPrimary,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
    );
  }

  Widget _buildAthleteCard(Map<String, dynamic> athlete) {
    return InfoCard(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => CoachAthleteDetailScreen(
              athleteId: athlete['user_id'],
              athleteName: athlete['full_name'],
            ),
          ),
        );
      },
      padding: const EdgeInsets.all(AppTheme.spacing16),
      child: Row(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: AppTheme.accentTeal,
            backgroundImage: athlete['avatar_url'] != null
                ? NetworkImage(athlete['avatar_url'])
                : null,
            child: athlete['avatar_url'] == null
                ? Text(
                    (athlete['full_name'] ?? 'A')[0].toUpperCase(),
                    style: const TextStyle(
                      fontSize: 20,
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
                  athlete['full_name'] ?? 'Athlete',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: AppTheme.spacing4),
                Text(
                  'View profile →',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppTheme.textSecondary,
                      ),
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
              Icons.people_outline,
              size: 64,
              color: AppTheme.textTertiary,
            ),
            const SizedBox(height: AppTheme.spacing24),
            Text(
              'No athletes',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: AppTheme.spacing8),
            Text(
              _selectedFilter == 1
                  ? 'No pending requests'
                  : 'No athletes in this category',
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
}

