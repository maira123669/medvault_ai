import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../home/home_screen.dart';
import '../reports/reports_screen.dart';
import '../ai_assistant/ai_assistant_screen.dart';
import '../appointments/appointments_screen.dart';
import '../profile/profile_screen.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int selectedIndex = 0;

  final pages = const [
    HomeScreen(),
    ReportsScreen(),
    AIAssistantScreen(),
    AppointmentsScreen(),
    ProfileScreen(),
  ];

  void goToTab(int index) {
    if (index < 0 || index >= pages.length) return;
    setState(() => selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: IndexedStack(
          index: selectedIndex,
          children: pages,
        ),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: NavigationBar(
          height: 70,
          selectedIndex: selectedIndex,
          backgroundColor: Colors.white,
          indicatorColor: AppColors.pale,
          elevation: 0,
          onDestinationSelected: goToTab,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home, color: AppColors.teal),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Icon(Icons.folder_open_outlined),
              selectedIcon: Icon(Icons.folder, color: AppColors.teal),
              label: 'Reports',
            ),
            NavigationDestination(
              icon: Icon(Icons.auto_awesome_outlined, color: AppColors.teal),
              selectedIcon: Icon(Icons.auto_awesome, color: AppColors.teal),
              label: 'Ask AI',
            ),
            NavigationDestination(
              icon: Icon(Icons.calendar_month_outlined),
              selectedIcon: Icon(Icons.calendar_month, color: AppColors.teal),
              label: 'Appointments',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person, color: AppColors.teal),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}

void goToTab(BuildContext context, int index) {
  context.findAncestorStateOfType<_MainNavigationState>()?.goToTab(index);
}
