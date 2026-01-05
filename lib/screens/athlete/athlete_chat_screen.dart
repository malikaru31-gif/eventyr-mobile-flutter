import 'package:flutter/material.dart';
import '../../services/supabase_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_scaffold.dart';
import '../../widgets/info_card.dart';

class AthleteChatScreen extends StatefulWidget {
  const AthleteChatScreen({super.key});

  @override
  State<AthleteChatScreen> createState() => _AthleteChatScreenState();
}

class _AthleteChatScreenState extends State<AthleteChatScreen> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _coaches = [];
  String? _selectedCoachId;
  List<Map<String, dynamic>> _messages = [];
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    _loadCoachesAndMessages();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadCoachesAndMessages() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final user = SupabaseService.client.auth.currentUser;
      if (user == null) return;

      // Load linked coaches
      final linksResponse = await SupabaseService.client
          .from('athlete_coach_links')
          .select('coach_user_id, status')
          .eq('athlete_user_id', user.id)
          .eq('status', 'active')
          .limit(10);

      final coachIds = (linksResponse as List)
          .map((link) => link['coach_user_id'] as String)
          .toList();

      if (coachIds.isEmpty) {
        setState(() {
          _coaches = [];
          _isLoading = false;
        });
        return;
      }

      // Load coach profiles
      final coaches = <Map<String, dynamic>>[];
      for (final coachId in coachIds) {
        try {
          final profileResponse = await SupabaseService.client
              .from('profiles')
              .select('user_id, full_name')
              .eq('user_id', coachId)
              .maybeSingle();

          if (profileResponse != null) {
            coaches.add(profileResponse);
          }
        } catch (e) {
          // Skip on error
        }
      }

      setState(() {
        _coaches = coaches;
        if (_coaches.isNotEmpty && _selectedCoachId == null) {
          _selectedCoachId = _coaches.first['user_id'];
        }
      });

      if (_selectedCoachId != null) {
        await _loadMessages(_selectedCoachId!);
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

  Future<void> _loadMessages(String coachId) async {
    try {
      final user = SupabaseService.client.auth.currentUser;
      if (user == null) return;

      // TODO: Load messages from chat_threads/chat_messages tables
      // For now, show empty state
      setState(() {
        _messages = [];
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _sendMessage() async {
    if (_messageController.text.trim().isEmpty || _selectedCoachId == null) return;

    setState(() {
      _isSending = true;
    });

    try {
      final user = SupabaseService.client.auth.currentUser;
      if (user == null) return;

      final messageText = _messageController.text.trim();

      // TODO: Send message via chat_messages table
      // For now, just show a placeholder
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Chat functionality coming soon'),
        ),
      );

      _messageController.clear();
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
          : _coaches.isEmpty
              ? _buildNoCoachState()
              : Column(
                  children: [
                    // Coach Selector (if multiple coaches)
                    if (_coaches.length > 1)
                      Container(
                        height: 60,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppTheme.spacing16,
                          vertical: AppTheme.spacing8,
                        ),
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: _coaches.length,
                          itemBuilder: (context, index) {
                            final coach = _coaches[index];
                            final isSelected = coach['user_id'] == _selectedCoachId;
                            return Padding(
                              padding: const EdgeInsets.only(right: AppTheme.spacing8),
                              child: FilterChip(
                                label: Text(coach['full_name'] ?? 'Coach'),
                                selected: isSelected,
                                onSelected: (selected) {
                                  if (selected) {
                                    setState(() {
                                      _selectedCoachId = coach['user_id'];
                                    });
                                    _loadMessages(coach['user_id']);
                                  }
                                },
                                selectedColor: AppTheme.accentTeal,
                                labelStyle: TextStyle(
                                  color: isSelected ? Colors.black : AppTheme.textPrimary,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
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
                                    borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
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
                                      child: CircularProgressIndicator(strokeWidth: 2),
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

  Widget _buildNoCoachState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacing32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.message,
              size: 64,
              color: AppTheme.textTertiary,
            ),
            const SizedBox(height: AppTheme.spacing24),
            Text(
              'No coach linked',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: AppTheme.spacing8),
            Text(
              'Connect with a coach to start messaging',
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
              'Start a conversation with your coach',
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
    final isMe = message['sender_id'] ==
        SupabaseService.client.auth.currentUser?.id;
    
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
                (message['sender_name'] ?? 'C')[0].toUpperCase(),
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
                    message['content'] ?? '',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: isMe ? Colors.black : AppTheme.textPrimary,
                        ),
                  ),
                  if (message['created_at'] != null) ...[
                    const SizedBox(height: AppTheme.spacing4),
                    Text(
                      _formatTime(message['created_at']),
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: isMe
                                ? Colors.black54
                                : AppTheme.textTertiary,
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
                (SupabaseService.client.auth.currentUser?.email
                        ?.substring(0, 1)
                        .toUpperCase() ??
                    'A'),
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

