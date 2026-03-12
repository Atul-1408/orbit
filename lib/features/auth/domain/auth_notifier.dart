import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:orbit/shared/models/user_model.dart';
import 'package:orbit/features/auth/data/auth_repository.dart';
import 'package:orbit/core/dio_provider.dart';
import 'package:orbit/core/exceptions.dart';

/// Authentication state notifier
class AuthNotifier extends StateNotifier<AuthState> {
  final AuthRepository _repository;
  final Ref _ref;

  AuthNotifier(this._repository, this._ref) : super(AuthInitial()) {
    checkAuthStatus();
  }

  // Login
  Future<void> login({
    required String username,
    required String password,
  }) async {
    state = AuthLoading();
    // Cancel any pending unauthorized signal from startup 401s so a stale
    // signal can't force-logout the user immediately after login succeeds.
    _ref.read(isUnauthorizedProvider.notifier).state = false;

    try {
      await _repository.login(username: username, password: password);
      await loadUser();
    } on ApiException catch (e) {
      state = AuthError(message: e.message);
    } catch (e) {
      state = AuthError(message: e.toString());
    }
  }

  // Register
  Future<void> register({
    required String username,
    required String password,
    String? email,
  }) async {
    state = AuthLoading();

    try {
      await _repository.register(
        username: username,
        password: password,
        email: email,
      );
      // Auto-login after registration
      await login(username: username, password: password);
    } on ApiException catch (e) {
      state = AuthError(message: e.message);
    } catch (e) {
      state = AuthError(message: e.toString());
    }
  }

  // Load current user
  Future<void> loadUser() async {
    state = AuthLoading();

    try {
      final user = await _repository.getCurrentUser();
      state = AuthAuthenticated(user);
    } on ApiException catch (e) {
      state = AuthUnauthenticated(e.message);
    } catch (e) {
      state = AuthUnauthenticated(e.toString());
    }
  }

  // Logout
  Future<void> logout() async {
    await _repository.logout();
    state = AuthUnauthenticated('Logged out');
  }

  // Handle unauthorized/session expired
  void forceLogout() {
    state = AuthUnauthenticated('Session expired');
  }

  // Check auth status
  Future<void> checkAuthStatus() async {
    if (_repository.isLoggedIn()) {
      await loadUser();
    } else {
      state = AuthUnauthenticated('Not logged in');
    }
  }
}

// Auth States
sealed class AuthState {
  const AuthState();
}

class AuthInitial extends AuthState {}

class AuthLoading extends AuthState {}

class AuthAuthenticated extends AuthState {
  final UserModel user;

  const AuthAuthenticated(this.user);
}

class AuthUnauthenticated extends AuthState {
  final String message;

  const AuthUnauthenticated(this.message);
}

class AuthError extends AuthState {
  final String message;

  const AuthError({required this.message});
}

// Provider for AuthNotifier
final authNotifierProvider = StateNotifierProvider<AuthNotifier, AuthState>((
  ref,
) {
  final repository = ref.watch(authRepositoryProvider);
  final notifier = AuthNotifier(repository, ref);

  // Listen for unauthorized signal from Dio interceptor
  ref.listen(isUnauthorizedProvider, (previous, next) {
    if (next == true) {
      notifier.forceLogout();
      // Reset signal
      ref.read(isUnauthorizedProvider.notifier).state = false;
    }
  });

  return notifier;
});
