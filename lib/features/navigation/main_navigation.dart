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
  bool _uploadOpening = false;

  final List<Widget> _screens = [
    HomeScreen(),
    const ReportsScreen(),
    const ShareScreen(),
    const ProfileScreen(),
  ];

  Future<void> _openUpload() async {
    if (_uploadOpening) return;
    setState(() => _uploadOpening = true);
    await Navigator.of(context)
        .push<bool>(MaterialPageRoute(builder: (_) => const UploadScreen()));
    if (mounted) {
      setState(() {
        _uploadOpening = false;
        _selectedIndex = 0;
      });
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

  int get _screenIndex =>
      _selectedIndex < 2 ? _selectedIndex : _selectedIndex - 1;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: IndexedStack(index: _screenIndex, children: _screens),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: AppColors.border)),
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
            iconSize: 24,
            showUnselectedLabels: true,
            selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w800),
            unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600),
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.home_outlined),
                activeIcon: Icon(Icons.home_rounded),
                label: 'Home',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.description_outlined),
                activeIcon: Icon(Icons.description_rounded),
                label: 'Reports',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.add_circle_outline_rounded, size: 27),
                activeIcon: Icon(Icons.add_circle_rounded, size: 27),
                label: 'Upload',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.qr_code_2_outlined),
                activeIcon: Icon(Icons.qr_code_2_rounded),
                label: 'Share',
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
