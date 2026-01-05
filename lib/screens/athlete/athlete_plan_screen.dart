import 'package:flutter/material.dart';
import '../../services/supabase_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_scaffold.dart';
import '../../widgets/section_header.dart';
import '../../widgets/info_card.dart';

class AthletePlanScreen extends StatefulWidget {
  const AthletePlanScreen({super.key});

  @override
  State<AthletePlanScreen> createState() => _AthletePlanScreenState();
}

class _AthletePlanScreenState extends State<AthletePlanScreen> {
  int _selectedView = 0; // 0 = Week, 1 = Month
  bool _isLoading = true;
  List<Map<String, dynamic>> _plannedSessions = [];

  @override
  void initState() {
    super.initState();
    _loadPlan();
  }

  Future<void> _loadPlan() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // TODO: Load training plan from database
      // For now, show empty state
      await Future.delayed(const Duration(milliseconds: 500));
      
      setState(() {
        _plannedSessions = [];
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
      title: 'Training Plan',
      body: Column(
        children: [
          // Segmented Control
          Container(
            margin: const EdgeInsets.all(AppTheme.spacing16),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
              border: Border.all(color: AppTheme.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _buildSegmentButton('Week', 0),
                ),
                Expanded(
                  child: _buildSegmentButton('Month', 1),
                ),
              ],
            ),
          ),

          // Content
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: _loadPlan,
                    color: AppTheme.accentTeal,
                    child: _plannedSessions.isEmpty
                        ? _buildEmptyState()
                        : ListView(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppTheme.spacing16,
                            ),
                            children: [
                              ..._plannedSessions.map((session) => Padding(
                                    padding: const EdgeInsets.only(
                                      bottom: AppTheme.spacing12,
                                    ),
                                    child: _buildSessionCard(session),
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

  Widget _buildSegmentButton(String label, int index) {
    final isSelected = _selectedView == index;
    return InkWell(
      onTap: () {
        setState(() {
          _selectedView = index;
        });
      },
      borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: AppTheme.spacing12),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.accentTeal : Colors.transparent,
          borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: isSelected ? Colors.black : AppTheme.textSecondary,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return ListView(
      padding: const EdgeInsets.all(AppTheme.spacing16),
      children: [
        InfoCard(
          padding: const EdgeInsets.all(AppTheme.spacing32),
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
                'Your coach hasn\'t created a training plan yet',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppTheme.textSecondary,
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppTheme.spacing32),
              OutlinedButton.icon(
                onPressed: () {
                  // Navigate to chat to request plan
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Navigate to chat to request plan'),
                    ),
                  );
                },
                icon: const Icon(Icons.message),
                label: const Text('Request Plan from Coach'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSessionCard(Map<String, dynamic> session) {
    return InfoCard(
      onTap: () {
        _showSessionDetail(session);
      },
      padding: const EdgeInsets.all(AppTheme.spacing16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(AppTheme.spacing8),
                decoration: BoxDecoration(
                  color: AppTheme.accentTeal.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
                ),
                child: const Icon(
                  Icons.fitness_center,
                  size: 20,
                  color: AppTheme.accentTeal,
                ),
              ),
              const SizedBox(width: AppTheme.spacing12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      session['title'] ?? 'Training Session',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    if (session['coach'] != null)
                      Text(
                        'Coach: ${session['coach']}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppTheme.textSecondary,
                            ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (session['duration'] != null) ...[
            const SizedBox(height: AppTheme.spacing12),
            Row(
              children: [
                Icon(
                  Icons.timer,
                  size: 16,
                  color: AppTheme.textTertiary,
                ),
                const SizedBox(width: AppTheme.spacing8),
                Text(
                  'Duration: ${session['duration']}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppTheme.textSecondary,
                      ),
                ),
              ],
            ),
          ],
          if (session['notes'] != null) ...[
            const SizedBox(height: AppTheme.spacing8),
            Text(
              session['notes'],
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppTheme.textSecondary,
                  ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );
  }

  void _showSessionDetail(Map<String, dynamic> session) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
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
                    session['title'] ?? 'Training Session',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: AppTheme.spacing24),
                  // Goals, checklist, notes would go here
                  const SectionHeader(title: 'Session Details'),
                  const SizedBox(height: AppTheme.spacing16),
                  InfoCard(
                    padding: const EdgeInsets.all(AppTheme.spacing16),
                    child: Text(
                      session['notes'] ?? 'No details available',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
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
                    label: const Text('Add Note'),
                  ),
                  const SizedBox(height: AppTheme.spacing12),
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Request feedback feature coming soon'),
                        ),
                      );
                    },
                    icon: const Icon(Icons.feedback),
                    label: const Text('Request Coach Feedback'),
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

