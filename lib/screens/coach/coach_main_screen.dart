import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import 'coach_home_screen.dart';
import 'coach_athletes_screen.dart';
import 'coach_sessions_screen.dart';
import 'coach_review_screen.dart';
import 'coach_chat_screen.dart';

class CoachMainScreen extends StatefulWidget {
  const CoachMainScreen({super.key});

  @override
  State<CoachMainScreen> createState() => _CoachMainScreenState();
}

class _CoachMainScreenState extends State<CoachMainScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    const CoachHomeScreen(),
    const CoachAthletesScreen(),
    const CoachSessionsScreen(),
    const CoachReviewScreen(),
    const CoachChatScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundPrimary,
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        type: BottomNavigationBarType.fixed,
        backgroundColor: AppTheme.surfaceElevated,
        selectedItemColor: AppTheme.accentTeal,
        unselectedItemColor: AppTheme.textTertiary,
        selectedFontSize: 12,
        unselectedFontSize: 12,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard_outlined),
            activeIcon: Icon(Icons.dashboard),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.people_outlined),
            activeIcon: Icon(Icons.people),
            label: 'Athletes',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.sailing_outlined),
            activeIcon: Icon(Icons.sailing),
            label: 'Sessions',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.analytics_outlined),
            activeIcon: Icon(Icons.analytics),
            label: 'Review',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.message_outlined),
            activeIcon: Icon(Icons.message),
            label: 'Chat',
          ),
        ],
      ),
    );
  }
}

