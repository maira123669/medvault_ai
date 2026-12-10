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

  final List<Widget> _screens = [
    HomeScreen(),
    const ReportsScreen(),
    const AIAssistantScreen(),
    const ProfileScreen(),
  ];

  int get _bodyIndex {
    switch (_selectedIndex) {
      case 0:
        return 0;
      case 1:
        return 1;
      case 3:
        return 2;
      case 4:
        return 3;
      default:
        return 0;
    }
  }

  Future<void> _openUpload() async {
    if (_uploadOpening) return;

    setState(() => _uploadOpening = true);

    try {
      await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => const UploadScreen(),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _uploadOpening = false);
      }
    }
  }

  void _onItemTapped(int index) {
    if (index == 2) {
      _openUpload();
      return;
    }

    if (index < 0 || index > 4) return;

    setState(() => _selectedIndex = index);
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
          child: NavigationBar(
            selectedIndex: _selectedIndex,
            onDestinationSelected: _onItemTapped,
            backgroundColor: Colors.white,
            indicatorColor: AppColors.pale,
            elevation: 0,
            height: 68,
            labelBehavior:
                NavigationDestinationLabelBehavior.alwaysShow,
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded),
                label: 'Home',
              ),
              NavigationDestination(
                icon: Icon(Icons.folder_outlined),
                selectedIcon: Icon(Icons.folder_rounded),
                label: 'Records',
              ),
              NavigationDestination(
                icon: Icon(Icons.add_circle_outline_rounded, size: 29),
                selectedIcon: Icon(Icons.add_circle_rounded, size: 29),
                label: 'Upload',
              ),
              NavigationDestination(
                icon: Icon(Icons.auto_awesome_outlined),
                selectedIcon: Icon(Icons.auto_awesome_rounded),
                label: 'AI Assistant',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline_rounded),
                selectedIcon: Icon(Icons.person_rounded),
                label: 'Profile',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
