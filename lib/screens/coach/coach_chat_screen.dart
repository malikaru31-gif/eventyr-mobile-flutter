import 'package:flutter/material.dart';
import '../../services/supabase_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_scaffold.dart';
import '../../widgets/info_card.dart';
import 'coach_athletes_screen.dart';

class CoachChatScreen extends StatefulWidget {
  final String? athleteId;

  const CoachChatScreen({super.key, this.athleteId});

  @override
  State<CoachChatScreen> createState() => _CoachChatScreenState();
}

class _CoachChatScreenState extends State<CoachChatScreen> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _athletes = [];
  String? _selectedAthleteId;
  String? _selectedThreadId;
  List<Map<String, dynamic>> _messages = [];
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    _selectedAthleteId = widget.athleteId;
    _loadAthletes();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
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

      setState(() {
        _athletes = athletes;
        if (_athletes.isNotEmpty && _selectedAthleteId == null) {
          _selectedAthleteId = _athletes.first['user_id'];
        }
      });

      if (_selectedAthleteId != null) {
        await _loadThreadAndMessages(_selectedAthleteId!);
      } else {
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _loadThreadAndMessages(String athleteId) async {
    try {
      final user = SupabaseService.client.auth.currentUser;
      if (user == null) return;

      // Get or create thread
      final existingThread = await SupabaseService.client
          .from('chat_threads')
          .select('id')
          .eq('coach_user_id', user.id)
          .eq('athlete_user_id', athleteId)
          .maybeSingle();

      String? threadId;
      if (existingThread != null) {
        threadId = existingThread['id'] as String;
      } else {
        // Create new thread
        final newThread = await SupabaseService.client
            .from('chat_threads')
            .insert({
              'coach_user_id': user.id,
              'athlete_user_id': athleteId,
            })
            .select('id')
            .single();
        threadId = newThread['id'] as String;
      }

      setState(() {
        _selectedThreadId = threadId;
      });

      // Load messages
      if (threadId != null) {
        final messagesResponse = await SupabaseService.client
            .from('chat_messages')
            .select('*')
            .eq('thread_id', threadId)
            .order('created_at', ascending: true)
            .limit(100);

        setState(() {
          _messages = (messagesResponse as List).cast<Map<String, dynamic>>();
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _sendMessage() async {
    if (_messageController.text.trim().isEmpty ||
        _selectedThreadId == null) return;

    setState(() {
      _isSending = true;
    });

    try {
      final user = SupabaseService.client.auth.currentUser;
      if (user == null) return;

      final messageText = _messageController.text.trim();

      await SupabaseService.client
          .from('chat_messages')
          .insert({
            'thread_id': _selectedThreadId,
            'sender_user_id': user.id,
            'message': messageText,
          });

      _messageController.clear();
      await _loadThreadAndMessages(_selectedAthleteId!);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to send message: $e')),
      );
    } finally {
      setState(() {
        _isSending = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Chat',
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _athletes.isEmpty
              ? _buildNoAthletesState()
              : Column(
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
                            final isSelected =
                                athlete['user_id'] == _selectedAthleteId;
                            return Padding(
                              padding:
                                  const EdgeInsets.only(right: AppTheme.spacing8),
                              child: FilterChip(
                                label: Text(athlete['full_name'] ?? 'Athlete'),
                                selected: isSelected,
                                onSelected: (selected) {
                                  if (selected) {
                                    setState(() {
                                      _selectedAthleteId = athlete['user_id'];
                                    });
                                    _loadThreadAndMessages(athlete['user_id']);
                                  }
                                },
                                selectedColor: AppTheme.accentTeal,
                                labelStyle: TextStyle(
                                  color: isSelected
                                      ? Colors.black
                                      : AppTheme.textPrimary,
                                  fontWeight: isSelected
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                ),
                              ),
                            );
                          },
                        ),
                      ),

                    // Messages List
                    Expanded(
                      child: _messages.isEmpty
                          ? _buildEmptyMessagesState()
                          : ListView.builder(
                              controller: _scrollController,
                              padding: const EdgeInsets.all(AppTheme.spacing16),
                              itemCount: _messages.length,
                              itemBuilder: (context, index) {
                                final message = _messages[index];
                                return _buildMessageBubble(message);
                              },
                            ),
                    ),

                    // Message Input
                    Container(
                      padding: const EdgeInsets.all(AppTheme.spacing16),
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        border: Border(
                          top: BorderSide(color: AppTheme.border),
                        ),
                      ),
                      child: SafeArea(
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _messageController,
                                decoration: InputDecoration(
                                  hintText: 'Type a message...',
                                  border: OutlineInputBorder(
                                    borderRadius:
                                        BorderRadius.circular(AppTheme.radiusLarge),
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: AppTheme.spacing16,
                                    vertical: AppTheme.spacing12,
                                  ),
                                ),
                                maxLines: null,
                                textInputAction: TextInputAction.send,
                                onSubmitted: (_) => _sendMessage(),
                              ),
                            ),
                            const SizedBox(width: AppTheme.spacing12),
                            IconButton(
                              onPressed: _isSending ? null : _sendMessage,
                              icon: _isSending
                                  ? const SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.send),
                              style: IconButton.styleFrom(
                                backgroundColor: AppTheme.accentTeal,
                                foregroundColor: Colors.black,
                                padding: const EdgeInsets.all(AppTheme.spacing12),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }

  Widget _buildNoAthletesState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacing32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.message_outlined,
              size: 64,
              color: AppTheme.textTertiary,
            ),
            const SizedBox(height: AppTheme.spacing24),
            Text(
              'No athletes linked',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: AppTheme.spacing8),
            Text(
              'Connect with athletes to start messaging',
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

  Widget _buildEmptyMessagesState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacing32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.chat_bubble_outline,
              size: 64,
              color: AppTheme.textTertiary,
            ),
            const SizedBox(height: AppTheme.spacing24),
            Text(
              'No messages yet',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: AppTheme.spacing8),
            Text(
              'Start a conversation with your athlete',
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

  Widget _buildMessageBubble(Map<String, dynamic> message) {
    final user = SupabaseService.client.auth.currentUser;
    final isMe = message['sender_user_id'] == user?.id;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppTheme.spacing12),
      child: Row(
        mainAxisAlignment:
            isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          if (!isMe) ...[
            CircleAvatar(
              radius: 16,
              backgroundColor: AppTheme.accentTeal,
              child: Text(
                (_athletes.firstWhere(
                      (a) => a['user_id'] == message['sender_user_id'],
                      orElse: () => {'full_name': 'A'},
                    )['full_name'] ??
                    'A')[0].toUpperCase(),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
            ),
            const SizedBox(width: AppTheme.spacing8),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.spacing16,
                vertical: AppTheme.spacing12,
              ),
              decoration: BoxDecoration(
                color: isMe ? AppTheme.accentTeal : AppTheme.surface,
                borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
                border: isMe
                    ? null
                    : Border.all(color: AppTheme.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    message['message'] ?? '',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: isMe ? Colors.black : AppTheme.textPrimary,
                        ),
                  ),
                  if (message['created_at'] != null) ...[
                    const SizedBox(height: AppTheme.spacing4),
                    Text(
                      _formatTime(message['created_at']),
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: isMe ? Colors.black54 : AppTheme.textTertiary,
                          ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (isMe) ...[
            const SizedBox(width: AppTheme.spacing8),
            CircleAvatar(
              radius: 16,
              backgroundColor: AppTheme.surface,
              child: Text(
                (user?.email?.substring(0, 1).toUpperCase() ?? 'C'),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _formatTime(dynamic dateString) {
    if (dateString == null) return '';
    try {
      final date = DateTime.parse(dateString.toString());
      final now = DateTime.now();
      final difference = now.difference(date);

      if (difference.inMinutes < 1) {
        return 'Just now';
      } else if (difference.inHours < 1) {
        return '${difference.inMinutes}m ago';
      } else if (difference.inDays < 1) {
        return '${difference.inHours}h ago';
      } else {
        return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
      }
    } catch (e) {
      return '';
    }
  }
}

