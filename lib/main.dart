import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'core/theme/app_theme.dart';
import 'core/constants/app_colors.dart';
import 'core/services/notification_service.dart';
import 'core/services/preferences_service.dart';
import 'core/services/offline_pin_service.dart';
import 'firebase_options.dart';

import 'features/splash/splash_screen.dart';
import 'features/auth/login_screen.dart';
import 'features/navigation/main_navigation.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  await NotificationService.initialize();
  await PreferencesService.instance.init();

  runApp(const MedVaultApp());
}

class MedVaultApp extends StatelessWidget {
  const MedVaultApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: PreferencesService.instance,
      builder: (context, _) {
        final prefs = PreferencesService.instance;

        return MaterialApp(
          title: 'MedVault AI',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: prefs.flutterThemeMode,
          builder: (context, child) {
            return Directionality(
              textDirection: prefs.textDirection,
              child: child!,
            );
          },
          home: const SplashScreen(),
        );
      },
    );
  }
}

class MedVaultAuthGate extends StatefulWidget {
  const MedVaultAuthGate({super.key});

  @override
  State<MedVaultAuthGate> createState() => _MedVaultAuthGateState();
}

class _MedVaultAuthGateState extends State<MedVaultAuthGate> {
  final Map<String, Future<void>> _onlineFutures = {};

  Future<void> _prepareOnlineUser(User user) async {
    final email = user.email ?? '';
    final displayName = user.displayName?.trim().isNotEmpty == true
        ? user.displayName!.trim()
        : (email.split('@').first.isNotEmpty
            ? email.split('@').first
            : 'User');

    await OfflinePinService.instance.saveAccount(
      uid: user.uid,
      email: email,
      displayName: displayName,
    );
  }

  Widget _loadingScreen() {
    return const Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: CircularProgressIndicator(
          color: AppColors.teal,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, authSnapshot) {
        if (authSnapshot.connectionState == ConnectionState.waiting) {
          return _loadingScreen();
        }

        final user = authSnapshot.data;

        // Signed out: always show normal Login.
        if (user == null) {
          return const LoginScreen();
        }

        // Online account: save account metadata, then open Dashboard.
        final future = _onlineFutures.putIfAbsent(
          user.uid,
          () => _prepareOnlineUser(user),
        );

        return FutureBuilder<void>(
          future: future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return _loadingScreen();
            }

            if (snapshot.hasError) {
              return Scaffold(
                body: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Could not prepare secure account access.',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: () {
                            setState(() {
                              _onlineFutures.remove(user.uid);
                            });
                          },
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }

            return const MainNavigation();
          },
        );
      },
    );
  }
}
