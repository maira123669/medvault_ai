import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../home/home_screen.dart';
import '../reports/reports_screen.dart';
import '../reports/upload_screen.dart';
import '../share/share_screen.dart';
import '../profile/profile_screen.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _selectedIndex = 0;

  late final List<Widget> _screens = [
    HomeScreen(),
    ReportsScreen(),
    const UploadScreen(),
    const ShareScreen(),
    ProfileScreen(),
  ];

  static const List<BottomNavigationBarItem> _items = [
    BottomNavigationBarItem(
      icon: Icon(Icons.home_outlined),
      activeIcon: Icon(Icons.home_rounded),
      label: 'Home',
    ),
    BottomNavigationBarItem(
      icon: Icon(Icons.folder_open_outlined),
      activeIcon: Icon(Icons.folder_rounded),
      label: 'Reports',
    ),
    BottomNavigationBarItem(
      icon: Icon(Icons.cloud_upload_outlined),
      activeIcon: Icon(Icons.cloud_upload_rounded),
      label: 'Upload',
    ),
    BottomNavigationBarItem(
      icon: Icon(Icons.share_outlined),
      activeIcon: Icon(Icons.share_rounded),
      label: 'Share',
    ),
    BottomNavigationBarItem(
      icon: Icon(Icons.person_outline_rounded),
      activeIcon: Icon(Icons.person_rounded),
      label: 'Profile',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: IndexedStack(index: _selectedIndex, children: _screens),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: AppColors.border, width: 1)),
          ),
          child: BottomNavigationBar(
            currentIndex: _selectedIndex,
            onTap: (index) {
              if (index >= 0 && index < _screens.length) {
                setState(() => _selectedIndex = index);
              }
            },
            type: BottomNavigationBarType.fixed,
            backgroundColor: Colors.white,
            selectedItemColor: AppColors.teal,
            unselectedItemColor: AppColors.muted,
            selectedFontSize: 10,
            unselectedFontSize: 10,
            showUnselectedLabels: true,
            elevation: 0,
            iconSize: 22,
            items: _items,
          ),
        ),
      ),
    );
  }
}
