import 'package:flutter/material.dart';
import '../../services/supabase_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_scaffold.dart';
import '../../widgets/section_header.dart';
import '../../widgets/info_card.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _isLoading = true;
  String? _userEmail;
  String? _userName;
  String? _userRole;
  String? _userId;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final user = SupabaseService.client.auth.currentUser;
      if (user == null) return;

      final profileResponse = await SupabaseService.client
          .from('profiles')
          .select('full_name, is_coach')
          .eq('user_id', user.id)
          .maybeSingle();

      setState(() {
        _userEmail = user.email;
        _userName = profileResponse?['full_name'] ?? user.email?.split('@')[0];
        _userRole = profileResponse?['is_coach'] == true ? 'Coach' : 'Athlete';
        _userId = user.id;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading profile: $e')),
        );
      }
    }
  }

  String _getInitials(String? name) {
    if (name == null || name.isEmpty) return '?';
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name[0].toUpperCase();
  }

  Future<void> _handleLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await SupabaseService.client.auth.signOut();
      // AuthWrapper in main.dart will automatically redirect to LoginScreen
      // when it detects the session is null
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return AppScaffold(
        title: 'Profile',
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return AppScaffold(
      title: 'Profile',
      body: RefreshIndicator(
        onRefresh: _loadProfile,
        color: AppTheme.accentTeal,
        child: ListView(
          padding: const EdgeInsets.all(AppTheme.spacing16),
          children: [
            // Avatar & Basic Info
            InfoCard(
              padding: const EdgeInsets.all(AppTheme.spacing24),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 50,
                    backgroundColor: AppTheme.accentTeal,
                    child: Text(
                      _getInitials(_userName),
                      style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppTheme.spacing16),
                  Text(
                    _userName ?? 'Not set',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: AppTheme.spacing8),
                  Text(
                    _userRole ?? 'Unknown',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppTheme.accentTeal,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: AppTheme.spacing32),

            // Account Details
            const SectionHeader(title: 'Account Details'),
            const SizedBox(height: AppTheme.spacing16),
            InfoCard(
              padding: const EdgeInsets.all(AppTheme.spacing16),
              child: Column(
                children: [
                  _buildDetailRow(
                    icon: Icons.email,
                    label: 'Email',
                    value: _userEmail ?? 'Not set',
                  ),
                  const Divider(),
                  _buildDetailRow(
                    icon: Icons.badge,
                    label: 'Role',
                    value: _userRole ?? 'Unknown',
                  ),
                  const Divider(),
                  _buildDetailRow(
                    icon: Icons.person,
                    label: 'Full Name',
                    value: _userName ?? 'Not set',
                  ),
                ],
              ),
            ),

            const SizedBox(height: AppTheme.spacing32),

            // Actions
            const SectionHeader(title: 'Actions'),
            const SizedBox(height: AppTheme.spacing16),
            InfoCard(
              padding: const EdgeInsets.all(AppTheme.spacing16),
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.edit),
                    title: const Text('Edit Profile'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Profile editing coming soon'),
                        ),
                      );
                    },
                    contentPadding: EdgeInsets.zero,
                  ),
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.download),
                    title: const Text('Export My Data'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Data export coming soon'),
                        ),
                      );
                    },
                    contentPadding: EdgeInsets.zero,
                  ),
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.logout, color: AppTheme.error),
                    title: const Text(
                      'Logout',
                      style: TextStyle(color: AppTheme.error),
                    ),
                    trailing: const Icon(Icons.chevron_right, color: AppTheme.error),
                    onTap: () {
                      _handleLogout();
                    },
                    contentPadding: EdgeInsets.zero,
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

  Widget _buildDetailRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppTheme.spacing8),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppTheme.textSecondary),
          const SizedBox(width: AppTheme.spacing16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppTheme.textSecondary,
                      ),
                ),
                const SizedBox(height: AppTheme.spacing4),
                Text(
                  value,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

