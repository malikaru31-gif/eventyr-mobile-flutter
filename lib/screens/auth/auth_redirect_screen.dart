import 'package:flutter/material.dart';
import '../../services/supabase_service.dart';
import '../sessions/sessions_screen.dart';
import '../coach/coach_dashboard_screen.dart';
import '../athlete/athlete_main_screen.dart';
import '../coach/coach_main_screen.dart';

class AuthRedirectScreen extends StatefulWidget {
  const AuthRedirectScreen({super.key});

  @override
  State<AuthRedirectScreen> createState() => _AuthRedirectScreenState();
}

class _AuthRedirectScreenState extends State<AuthRedirectScreen> {
  bool _isLoading = true;
  bool? _isCoach;

  @override
  void initState() {
    super.initState();
    _checkUserRole();
  }

  Future<void> _checkUserRole() async {
    try {
      final user = SupabaseService.client.auth.currentUser;
      if (user == null) {
        setState(() {
          _isLoading = false;
        });
        return;
      }

      final profileResponse = await SupabaseService.client
          .from('profiles')
          .select('is_coach')
          .eq('user_id', user.id)
          .maybeSingle();

      setState(() {
        _isCoach = profileResponse?['is_coach'] ?? false;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _isCoach = false; // Default to athlete view
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    // Navigate based on role
    if (_isCoach == true) {
      return const CoachMainScreen();
    } else {
      return const AthleteMainScreen();
    }
  }
}

