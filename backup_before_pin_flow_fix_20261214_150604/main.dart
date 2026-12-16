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
import 'features/offline/pin_access_screen.dart';
import 'features/offline/offline_workspace_screen.dart';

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
  final Map<String, Future<bool>> _onlineFutures = {};

  Future<Map<String, String>?>? _offlineFuture;

  Map<String, String>? _offlineAccount;

  String? _setupCompletedUid;

  bool _forceLogin = false;

  Future<bool> _prepareOnlineUser(User user) async {
    final email = user.email ?? '';
    final displayName = user.displayName?.trim().isNotEmpty == true
        ? user.displayName!.trim()
        : (email.split('@').first.isNotEmpty
            ? email.split('@').first
            : 'User');

    // Ensure the saved offline account belongs to this Firebase user.
    await OfflinePinService.instance.saveAccount(
      uid: user.uid,
      email: email,
      displayName: displayName,
    );

    // A fresh online login allows us to leave the forced-login screen.
    _forceLogin = false;
    _offlineFuture = null;
    _offlineAccount = null;

    return OfflinePinService.instance.hasConfiguredPin();
  }

  Future<Map<String, String>?> _prepareOfflineAccount() async {
    final service = OfflinePinService.instance;

    if (!await service.hasConfiguredPin()) {
      return null;
    }

    return service.getSavedAccount();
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

        // ONLINE FIREBASE SESSION
        if (user != null) {
          final onlineFuture = _onlineFutures.putIfAbsent(
            user.uid,
            () => _prepareOnlineUser(user),
          );

          return FutureBuilder<bool>(
            future: onlineFuture,
            builder: (context, pinSnapshot) {
              if (pinSnapshot.connectionState ==
                  ConnectionState.waiting) {
                return _loadingScreen();
              }

              if (pinSnapshot.hasError) {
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

              if (_setupCompletedUid == user.uid ||
                  pinSnapshot.data == true) {
                return const MainNavigation();
              }

              return PinSetupScreen(
                key: ValueKey('setup_${user.uid}'),
                onComplete: () {
                  setState(() {
                    _setupCompletedUid = user.uid;
                  });
                },
              );
            },
          );
        }

        // OFFLINE WORKSPACE AFTER SUCCESSFUL PIN UNLOCK
        if (_offlineAccount != null) {
          return OfflineWorkspaceScreen(
            account: _offlineAccount!,
            onReturnToLogin: () {
              setState(() {
                _offlineAccount = null;
                _forceLogin = true;
              });
            },
          );
        }

        // USER EXPLICITLY RETURNED TO ONLINE LOGIN
        if (_forceLogin) {
          return const LoginScreen();
        }

        // FIREBASE SIGNED OUT: CHECK FOR A SAVED OFFLINE PIN
        _offlineFuture ??= _prepareOfflineAccount();

        return FutureBuilder<Map<String, String>?>(
          future: _offlineFuture,
          builder: (context, offlineSnapshot) {
            if (offlineSnapshot.connectionState ==
                ConnectionState.waiting) {
              return _loadingScreen();
            }

            if (offlineSnapshot.hasError) {
              return const LoginScreen();
            }

            final account = offlineSnapshot.data;

            if (account == null) {
              return const LoginScreen();
            }

            return PinUnlockScreen(
              key: const ValueKey('offline_pin_unlock'),
              onUnlocked: (unlockedAccount) {
                setState(() {
                  _offlineAccount = unlockedAccount;
                });
              },
              onLoginWithAnotherAccount: () {
                setState(() {
                  _forceLogin = true;
                  _offlineFuture = null;
                  _offlineAccount = null;
                });
              },
            );
          },
        );
      },
    );
  }
}

