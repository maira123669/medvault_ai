import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_strings.dart';
import '../../core/services/preferences_service.dart';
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
        PageRouteBuilder(
          pageBuilder: (_, __, ___) => const UploadScreen(),
          transitionsBuilder: (_, animation, __, child) {
            return SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 1),
                end: Offset.zero,
              ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
              child: child,
            );
          },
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
    final prefs = PreferencesService.instance;
    final lang = prefs.language;

    return Directionality(
      textDirection: prefs.textDirection,
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,

        body: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          switchInCurve: Curves.easeOut,
          switchOutCurve: Curves.easeIn,
          child: KeyedSubtree(
            key: ValueKey<int>(_bodyIndex),
            child: _screens[_bodyIndex],
          ),
        ),

        bottomNavigationBar: SafeArea(
          top: false,
          child: Container(
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              boxShadow: [
                BoxShadow(
                  color: AppColors.dark.withValues(alpha: 0.05),
                  blurRadius: 16,
                  offset: const Offset(0, -4),
                ),
              ],
              border: const Border(
                top: BorderSide(
                  color: AppColors.border,
                  width: 0.8,
                ),
              ),
            ),
            child: NavigationBar(
              selectedIndex: _selectedIndex,
              onDestinationSelected: _onItemTapped,
              backgroundColor: Theme.of(context).cardColor,
              indicatorColor: AppColors.pale,
              elevation: 0,
              height: 68,
              labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
              destinations: [
                NavigationDestination(
                  icon: const Icon(Icons.home_outlined),
                  selectedIcon: const Icon(Icons.home_rounded),
                  label: AppStrings.get(lang, 'home'),
                ),
                NavigationDestination(
                  icon: const Icon(Icons.folder_outlined),
                  selectedIcon: const Icon(Icons.folder_rounded),
                  label: AppStrings.get(lang, 'records'),
                ),
                NavigationDestination(
                  icon: const Icon(Icons.add_circle_outline_rounded, size: 29),
                  selectedIcon: const Icon(Icons.add_circle_rounded, size: 29),
                  label: AppStrings.get(lang, 'upload'),
                ),
                NavigationDestination(
                  icon: const Icon(Icons.auto_awesome_outlined),
                  selectedIcon: const Icon(Icons.auto_awesome_rounded),
                  label: AppStrings.get(lang, 'ai_assistant'),
                ),
                NavigationDestination(
                  icon: const Icon(Icons.person_outline_rounded),
                  selectedIcon: const Icon(Icons.person_rounded),
                  label: AppStrings.get(lang, 'profile'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
