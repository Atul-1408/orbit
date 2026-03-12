import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/dio_provider.dart';
import '../../../shared/models/user_model.dart';
import '../../auth/data/auth_repository.dart';
import '../data/settings_repository.dart';

/// Settings state class
class SettingsState {
  final bool isLoading;
  final UserModel? userProfile;
  final ThemeMode themeMode;
  final bool notificationsEnabled;
  final String? error;

  SettingsState({
    this.isLoading = false,
    this.userProfile,
    this.themeMode = ThemeMode.system,
    this.notificationsEnabled = true,
    this.error,
  });

  SettingsState copyWith({
    bool? isLoading,
    UserModel? userProfile,
    ThemeMode? themeMode,
    bool? notificationsEnabled,
    String? error,
  }) {
    return SettingsState(
      isLoading: isLoading ?? this.isLoading,
      userProfile: userProfile ?? this.userProfile,
      themeMode: themeMode ?? this.themeMode,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      error: error ?? this.error,
    );
  }
}

/// Settings Notifier for managing app settings and user preferences
class SettingsNotifier extends StateNotifier<SettingsState> {
  final SettingsRepository _settingsRepository;
  final AuthRepository _authRepository;
  final SharedPreferences _prefs;

  SettingsNotifier(this._settingsRepository, this._authRepository, this._prefs)
      : super(SettingsState(
          themeMode: _loadThemeMode(_prefs),
          notificationsEnabled: _prefs.getBool('notifications_enabled') ?? true,
        ));

  static ThemeMode _loadThemeMode(SharedPreferences prefs) {
    final themeName = prefs.getString('theme_mode');
    if (themeName == null) return ThemeMode.system;
    return ThemeMode.values.firstWhere(
      (e) => e.name == themeName,
      orElse: () => ThemeMode.system,
    );
  }

  Future<void> loadUserProfile() async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final profile = await _settingsRepository.getUserProfile();
      state = state.copyWith(isLoading: false, userProfile: profile);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to load profile: ${e.toString()}',
      );
    }
  }

  Future<void> updateTheme(ThemeMode themeMode) async {
    state = state.copyWith(themeMode: themeMode);
    await _prefs.setString('theme_mode', themeMode.name);
  }

  Future<void> toggleNotifications(bool enabled) async {
    state = state.copyWith(notificationsEnabled: enabled);
    await _prefs.setBool('notifications_enabled', enabled);
    // TODO: Update external notification service if needed
  }

  Future<void> updateProfile({required String username, required String email}) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final updated = await _settingsRepository.updateProfile(
        username: username,
        email: email,
      );
      state = state.copyWith(isLoading: false, userProfile: updated);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      await _settingsRepository.changePassword(
        oldPassword: oldPassword,
        newPassword: newPassword,
      );
      state = state.copyWith(isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      rethrow;
    }
  }

  Future<void> logout() async {
    state = state.copyWith(isLoading: true);
    try {
      await _authRepository.logout();
      state = SettingsState(); // Reset state
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }
}

final settingsNotifierProvider =
    StateNotifierProvider<SettingsNotifier, SettingsState>((ref) {
  final settingsRepo = ref.watch(settingsRepositoryProvider);
  final authRepo = ref.watch(authRepositoryProvider);
  final prefs = ref.watch(sharedPreferencesProvider);
  return SettingsNotifier(settingsRepo, authRepo, prefs);
});
