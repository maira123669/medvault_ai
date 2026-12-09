
import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../ai_assistant/ai_assistant_screen.dart';
import '../home/home_screen.dart';
import '../profile/profile_screen.dart';
import '../reports/reports_screen.dart';
import '../reports/upload_screen.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _selectedIndex = 0;
  bool _uploadOpening = false;

  // Main application screens.
  // Upload opens separately through the center navigation button.
  final List<Widget> _screens = [
    HomeScreen(),
    const ReportsScreen(),
    const AIAssistantScreen(),
    const ProfileScreen(),
  ];

  // Connect bottom navigation indexes to screen indexes.
  int get _bodyIndex {
    switch (_selectedIndex) {
      case 0:
        return 0; // Summary
      case 1:
        return 1; // Records
      case 3:
        return 2; // Ask AI
      case 4:
        return 3; // Profile
      default:
        return 0;
    }
  }

  Future<void> _openUpload() async {
    if (_uploadOpening) return;

    setState(() {
      _uploadOpening = true;
    });

    try {
      await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => const UploadScreen(),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _uploadOpening = false;
        });
      }
    }
  }

  void _onItemTapped(int index) {
    if (index == 2) {
      _openUpload();
      return;
    }

    if (index < 0 || index > 4) return;

    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,

      body: IndexedStack(
        index: _bodyIndex,
        children: _screens,
      ),

      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(
              top: BorderSide(
                color: AppColors.border,
                width: 0.8,
              ),
            ),
          ),
          child: BottomNavigationBar(
            currentIndex: _selectedIndex,
            onTap: _onItemTapped,
            type: BottomNavigationBarType.fixed,
            backgroundColor: Colors.white,
            elevation: 0,
            selectedItemColor: AppColors.teal,
            unselectedItemColor: const Color(0xFF98A5B5),
            selectedFontSize: 11,
            unselectedFontSize: 10,
            iconSize: 22,
            showUnselectedLabels: true,

            selectedLabelStyle: const TextStyle(
              fontWeight: FontWeight.w800,
            ),
            unselectedLabelStyle: const TextStyle(
              fontWeight: FontWeight.w600,
            ),

            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.favorite_outline_rounded),
                activeIcon: Icon(Icons.favorite_rounded),
                label: 'Summary',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.folder_open_rounded),
                activeIcon: Icon(Icons.folder_rounded),
                label: 'Records',
              ),
              BottomNavigationBarItem(
                icon: Icon(
                  Icons.add_circle_outline_rounded,
                  size: 28,
                ),
                activeIcon: Icon(
                  Icons.add_circle_rounded,
                  size: 28,
                ),
                label: 'Upload',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.auto_awesome_outlined),
                activeIcon: Icon(Icons.auto_awesome_rounded),
                label: 'Ask AI',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.person_outline_rounded),
                activeIcon: Icon(Icons.person_rounded),
                label: 'Profile',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
