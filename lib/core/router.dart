import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/domain/auth_notifier.dart';
import '../features/auth/presentation/login_screen.dart';
import '../features/auth/presentation/register_screen.dart';
import '../features/career/presentation/career_screen.dart';
import '../features/finance/presentation/finance_screen.dart';
import '../features/health/presentation/health_screen.dart';
import '../features/home/presentation/dashboard_screen.dart';
import '../features/journal/presentation/journal_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import '../features/circles/presentation/circles_screen.dart';
import '../shared/widgets/main_scaffold.dart';

class AppRoutes {
  static const dashboard = '/';
  static const finance = '/finance';
  static const career = '/career';
  static const health = '/health';
  static const journal = '/journal';
  static const circles = '/circles';
  static const settings = '/settings';
}

final goRouterProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authNotifierProvider);
  final isLoggedIn = authState is AuthAuthenticated;

  return GoRouter(
    initialLocation: '/',
    redirect: (context, state) {
      final isLoggingIn =
          state.matchedLocation == '/login' ||
          state.matchedLocation == '/register';

      // Handle redirects based on state
      if (authState is AuthInitial || authState is AuthLoading) {
        return null; // Wait for initial check or loading to finish
      }

      final isUnauthenticated = authState is AuthUnauthenticated || authState is AuthError;

      // If unauthenticated and trying to access protected route, redirect to login
      if (isUnauthenticated && !isLoggingIn) {
        return '/login';
      }

      // If authenticated and trying to access login/register, redirect to home
      if (authState is AuthAuthenticated && isLoggingIn) {
        return '/';
      }

      return null;
    },
    routes: [
      // Auth routes
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),

      // Protected routes with MainScaffold
      GoRoute(
        path: AppRoutes.dashboard,
        pageBuilder: (context, state) => CustomTransitionPage(
          child: MainScaffold(child: const DashboardScreen()),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
        ),
      ),
      GoRoute(
        path: AppRoutes.finance,
        pageBuilder: (context, state) => CustomTransitionPage(
          child: MainScaffold(child: const FinanceScreen()),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
        ),
      ),
      GoRoute(
        path: AppRoutes.career,
        pageBuilder: (context, state) => CustomTransitionPage(
          child: MainScaffold(child: const CareerScreen()),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
        ),
      ),
      GoRoute(
        path: AppRoutes.health,
        pageBuilder: (context, state) => CustomTransitionPage(
          child: MainScaffold(child: const HealthScreen()),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
        ),
      ),
      GoRoute(
        path: AppRoutes.journal,
        pageBuilder: (context, state) => CustomTransitionPage(
          child: MainScaffold(child: const JournalScreen()),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
        ),
      ),
      GoRoute(
        path: AppRoutes.circles,
        pageBuilder: (context, state) => CustomTransitionPage(
          child: MainScaffold(child: const CirclesScreen()),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
        ),
      ),
      GoRoute(
        path: AppRoutes.settings,
        pageBuilder: (context, state) => CustomTransitionPage(
          child: MainScaffold(child: const SettingsScreen()),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
        ),
      ),
    ],
  );
});
