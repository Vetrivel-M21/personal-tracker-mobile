import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/config/feature_flags_provider.dart';
import 'core/services/play_update_service.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'features/activity/providers/activity_provider.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/auth/screens/login_screen.dart';
import 'features/navigation/screens/main_nav_shell.dart';
import 'features/notifications/providers/notifications_provider.dart';
import 'features/notifications/services/notification_engine.dart';
import 'features/onboarding/screens/awakening_onboarding_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  } catch (_) {}
  runApp(
    const ProviderScope(
      child: AuraApp(),
    ),
  );
}

class AuraApp extends ConsumerStatefulWidget {
  const AuraApp({super.key});

  @override
  ConsumerState<AuraApp> createState() => _AuraAppState();
}

class _AuraAppState extends ConsumerState<AuraApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(notificationsNotifierProvider.notifier).requestPermissions();
      PlayUpdateService.checkForUpdate();
      if (ref.read(authNotifierProvider).isAuthenticated) {
        ref.read(activityNotifierProvider.notifier).initialize();
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!ref.read(authNotifierProvider).isAuthenticated) return;
    if (state == AppLifecycleState.resumed) {
      ref.read(activityNotifierProvider.notifier).onAppResumed();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      ref.read(activityNotifierProvider.notifier).flushPendingSync();
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);
    ref.listen<AuthState>(authNotifierProvider, (prev, next) {
      if (next.isAuthenticated && !(prev?.isAuthenticated ?? false)) {
        ref.read(notificationsNotifierProvider.notifier).syncAfterLogin();
        ref.read(activityNotifierProvider.notifier).initialize();
      } else if (!next.isAuthenticated && (prev?.isAuthenticated ?? false)) {
        ref.read(notificationsNotifierProvider.notifier).onLogout();
      }
    });
    // Trigger feature flags fetch on app start (defaults to OFF if offline/failed).
    ref.watch(featureFlagsProvider);

    return MaterialApp(
      navigatorKey: appNavigatorKey,
      title: 'E-Ranker',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: _buildHome(authState),
    );
  }

  Widget _buildHome(AuthState authState) {
    switch (authState.status) {
      case AuthStatus.loading:
      case AuthStatus.initial:
        return const Scaffold(
          backgroundColor: AppColors.bgMain,
          body: Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          ),
        );
      case AuthStatus.authenticated:
        final user = authState.user;
        if (user != null &&
            (user.needsProfileSetup ||
                user.displayName.trim().isEmpty ||
                !user.onboardingCompleted ||
                !user.hasActivePlan)) {
          return const AwakeningOnboardingScreen();
        }
        return const MainNavShell();
      case AuthStatus.unauthenticated:
      case AuthStatus.error:
        return const LoginScreen();
    }
  }
}
