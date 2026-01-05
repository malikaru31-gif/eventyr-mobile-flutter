import 'package:flutter/material.dart';
import '../../services/supabase_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_scaffold.dart';
import '../sessions/live_session_screen.dart';

class JoinSessionScreen extends StatefulWidget {
  const JoinSessionScreen({super.key});

  @override
  State<JoinSessionScreen> createState() => _JoinSessionScreenState();
}

class _JoinSessionScreenState extends State<JoinSessionScreen> {
  final TextEditingController _sessionCodeController = TextEditingController();
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _sessionCodeController.dispose();
    super.dispose();
  }

  Future<void> _joinSession() async {
    final sessionCode = _sessionCodeController.text.trim();
    if (sessionCode.isEmpty) {
      setState(() {
        _errorMessage = 'Please enter a session code';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final user = SupabaseService.client.auth.currentUser;
      if (user == null) {
        setState(() {
          _errorMessage = 'Please log in to join a session';
          _isLoading = false;
        });
        return;
      }

      // Try to find session by ID (UUID format)
      // Session code could be the full UUID or last 6 chars
      String? sessionId;

      // Check if it's a full UUID
      if (sessionCode.length == 36) {
        sessionId = sessionCode;
      } else {
        // Search for session by matching last 6 characters of ID
        // Note: This is a simple approach - in production you might want a join_code column
        final sessionsResponse = await SupabaseService.client
            .from('sessions')
            .select('id')
            .eq('status', 'live')
            .limit(100);

        final sessions = sessionsResponse as List;
        for (final session in sessions) {
          final id = session['id'] as String;
          if (id.substring(id.length - 6) == sessionCode) {
            sessionId = id;
            break;
          }
        }
      }

      if (sessionId == null) {
        setState(() {
          _errorMessage = 'Session not found. Please check the code and try again.';
          _isLoading = false;
        });
        return;
      }

      // Verify session exists and is live
      final sessionResponse = await SupabaseService.client
          .from('sessions')
          .select('id, status, title')
          .eq('id', sessionId)
          .maybeSingle();

      if (sessionResponse == null) {
        setState(() {
          _errorMessage = 'Session not found';
          _isLoading = false;
        });
        return;
      }

      if (sessionResponse['status'] != 'live') {
        setState(() {
          _errorMessage = 'This session is no longer active';
          _isLoading = false;
        });
        return;
      }

      // Check if already a participant
      final existingParticipant = await SupabaseService.client
          .from('session_participants')
          .select('id')
          .eq('session_id', sessionId)
          .eq('user_id', user.id)
          .maybeSingle();

      if (existingParticipant == null) {
        // Join the session
        final profileResponse = await SupabaseService.client
            .from('profiles')
            .select('full_name')
            .eq('user_id', user.id)
            .maybeSingle();

        final displayName = profileResponse?['full_name'] ?? user.email?.split('@')[0] ?? 'Athlete';

        await SupabaseService.client.from('session_participants').insert({
          'session_id': sessionId,
          'user_id': user.id,
          'role': 'athlete',
          'display_name': displayName,
        });
      }

      // Navigate to live session screen
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => LiveSessionScreen(sessionId: sessionId!),
          ),
        );
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error joining session: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Join Session',
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppTheme.spacing24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: AppTheme.spacing32),
            Text(
              'Enter Session Code',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: AppTheme.spacing8),
            Text(
              'Ask your coach for the session code to join',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppTheme.textSecondary,
                  ),
            ),
            const SizedBox(height: AppTheme.spacing32),
            TextField(
              controller: _sessionCodeController,
              decoration: InputDecoration(
                labelText: 'Session Code',
                hintText: 'Enter code or session ID',
                errorText: _errorMessage,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                ),
              ),
              textCapitalization: TextCapitalization.characters,
              autofocus: true,
              onSubmitted: (_) => _joinSession(),
            ),
            const SizedBox(height: AppTheme.spacing32),
            ElevatedButton(
              onPressed: _isLoading ? null : _joinSession,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.accentTeal,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.spacing24,
                  vertical: AppTheme.spacing16,
                ),
              ),
              child: _isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.black),
                      ),
                    )
                  : const Text('Join Session'),
            ),
            const SizedBox(height: AppTheme.spacing16),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ],
        ),
      ),
    );
  }
}

