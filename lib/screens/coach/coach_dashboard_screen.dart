import 'package:flutter/material.dart';
import '../../services/supabase_service.dart';
import '../sessions/sessions_screen.dart';
import '../sessions/create_session_screen.dart';
import '../profile/profile_screen.dart';
import '../settings/settings_screen.dart';

class LinkedAthlete {
  final String userId;
  final String? fullName;
  final String? avatarUrl;

  LinkedAthlete({
    required this.userId,
    this.fullName,
    this.avatarUrl,
  });
}

class CoachDashboardScreen extends StatefulWidget {
  const CoachDashboardScreen({super.key});

  @override
  State<CoachDashboardScreen> createState() => _CoachDashboardScreenState();
}

class _CoachDashboardScreenState extends State<CoachDashboardScreen> {
  List<LinkedAthlete> _athletes = [];
  String? _selectedAthleteId;
  bool _isLoading = true;
  bool _isLoadingActivities = false;
  List<Map<String, dynamic>> _activities = [];

  @override
  void initState() {
    super.initState();
    _loadAthletes();
  }

  Future<void> _loadAthletes() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final user = SupabaseService.client.auth.currentUser;
      if (user == null) return;

      // Load linked athletes
      final linksResponse = await SupabaseService.client
          .from('athlete_coach_links')
          .select('athlete_user_id, status')
          .eq('coach_user_id', user.id)
          .eq('status', 'active')
          .limit(50);

      final athleteIds = (linksResponse as List)
          .map((link) => link['athlete_user_id'] as String)
          .toList();

      if (athleteIds.isEmpty) {
        setState(() {
          _athletes = [];
          _isLoading = false;
        });
        return;
      }

      // Load athlete profiles
      final athletes = <LinkedAthlete>[];

      // Load profiles one by one to avoid complex queries
      // This is simpler and avoids the IN filter complexity
      for (final athleteId in athleteIds) {
        try {
          final profileResponse = await SupabaseService.client
              .from('profiles')
              .select('user_id, full_name, avatar_url')
              .eq('user_id', athleteId)
              .maybeSingle();

          if (profileResponse != null) {
            athletes.add(
              LinkedAthlete(
                userId: profileResponse['user_id'] as String,
                fullName: profileResponse['full_name'] as String?,
                avatarUrl: profileResponse['avatar_url'] as String?,
              ),
            );
          }
        } catch (e) {
          // Skip on error, continue with next
        }
      }

      setState(() {
        _athletes = athletes;
        if (_athletes.isNotEmpty && _selectedAthleteId == null) {
          _selectedAthleteId = _athletes.first.userId;
          _loadAthleteActivities(_athletes.first.userId);
        }
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading athletes: $e')),
        );
      }
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _loadAthleteActivities(String athleteId) async {
    setState(() {
      _isLoadingActivities = true;
    });

    try {
      final activitiesResponse = await SupabaseService.client
          .from('activities')
          .select('*')
          .eq('user_id', athleteId)
          .order('start_at', ascending: false)
          .limit(20);

      setState(() {
        _activities = (activitiesResponse as List).cast<Map<String, dynamic>>();
        _isLoadingActivities = false;
      });
    } catch (e) {
      setState(() {
        _isLoadingActivities = false;
      });
    }
  }

  void _selectAthlete(String athleteId) {
    setState(() {
      _selectedAthleteId = athleteId;
    });
    _loadAthleteActivities(athleteId);
  }

  Future<void> _handleLogout() async {
    await SupabaseService.client.auth.signOut();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Coach Dashboard'),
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
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Athlete Selection Chips
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  height: 80,
                  child: _athletes.isEmpty
                      ? Center(
                          child: Text(
                            'No athletes linked yet',
                            style: TextStyle(color: Colors.grey.shade600),
                          ),
                        )
                      : ListView.builder(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: _athletes.length,
                          itemBuilder: (context, index) {
                            final athlete = _athletes[index];
                            final isSelected = _selectedAthleteId == athlete.userId;

                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: FilterChip(
                                selected: isSelected,
                                label: Text(athlete.fullName ?? 'Unknown'),
                                avatar: athlete.avatarUrl != null
                                    ? CircleAvatar(
                                        backgroundImage: NetworkImage(athlete.avatarUrl!),
                                        radius: 12,
                                      )
                                    : CircleAvatar(
                                        child: Text(
                                          (athlete.fullName ?? '?')[0].toUpperCase(),
                                        ),
                                        radius: 12,
                                      ),
                                onSelected: (selected) {
                                  if (selected) {
                                    _selectAthlete(athlete.userId);
                                  }
                                },
                                selectedColor: Theme.of(context).primaryColor.withValues(alpha: 0.2),
                                checkmarkColor: Theme.of(context).primaryColor,
                              ),
                            );
                          },
                        ),
                ),

                // Content Area
                Expanded(
                  child: _selectedAthleteId == null
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.person_search,
                                size: 64,
                                color: Colors.grey.shade400,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'Select an athlete to view their profile',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                        )
                      : _buildAthleteProfile(),
                ),
              ],
            ),
      bottomNavigationBar: BottomNavigationBar(
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.sailing),
            label: 'Sessions',
          ),
        ],
        currentIndex: 0,
        onTap: (index) {
          if (index == 1) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => const SessionsScreen(),
              ),
            );
          }
        },
      ),
    );
  }

  Widget _buildAthleteProfile() {
    final selectedAthlete = _athletes.firstWhere(
      (a) => a.userId == _selectedAthleteId,
      orElse: () => _athletes.first,
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Athlete Header
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundImage: selectedAthlete.avatarUrl != null
                        ? NetworkImage(selectedAthlete.avatarUrl!)
                        : null,
                    child: selectedAthlete.avatarUrl == null
                        ? Text(
                            (selectedAthlete.fullName ?? '?')[0].toUpperCase(),
                            style: const TextStyle(fontSize: 24),
                          )
                        : null,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          selectedAthlete.fullName ?? 'Unknown Athlete',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Athlete',
                          style: TextStyle(
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Quick Actions
          const Text(
            'Quick Actions',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildActionCard(
                icon: Icons.sailing,
                label: 'Sailing Sessions',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const SessionsScreen(),
                    ),
                  );
                },
              ),
              _buildActionCard(
                icon: Icons.add_circle,
                label: 'Create Session',
                onTap: () async {
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const CreateSessionScreen(),
                    ),
                  );
                  if (result != null) {
                    // Session created
                  }
                },
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Recent Activities
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Latest Activities',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              TextButton(
                onPressed: () {
                  // TODO: Navigate to full activities list
                },
                child: const Text('View All'),
              ),
            ],
          ),
          const SizedBox(height: 12),

          _isLoadingActivities
              ? const Center(child: CircularProgressIndicator())
              : _activities.isEmpty
                  ? Card(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Center(
                          child: Column(
                            children: [
                              Icon(
                                Icons.fitness_center,
                                size: 48,
                                color: Colors.grey.shade400,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'No activities yet',
                                style: TextStyle(color: Colors.grey.shade600),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _activities.length,
                      itemBuilder: (context, index) {
                        final activity = _activities[index];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            leading: const Icon(Icons.directions_run),
                            title: Text(activity['name'] ?? 'Activity'),
                            subtitle: Text(
                              _formatActivityDate(activity['start_at']),
                            ),
                            trailing: Text(
                              activity['distance_m'] != null
                                  ? '${(activity['distance_m'] / 1000).toStringAsFixed(1)} km'
                                  : '',
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            onTap: () {
                              // TODO: Navigate to activity detail
                            },
                          ),
                        );
                      },
                    ),
        ],
      ),
    );
  }

  Widget _buildActionCard({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Card(
        child: Container(
          width: 150,
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 32),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatActivityDate(dynamic dateString) {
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

