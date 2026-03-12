import 'package:flutter/foundation.dart';

/// API Configuration for Orbit Backend
class ApiConfig {
  // Use your local backend URL or production URL
  // NOTE: For physical devices, use your computer's local IP (e.g., 10.245.242.237)
  // For emulators, use 10.0.2.2
  // For physical devices, use your computer's local IP (e.g., 192.168.29.125)
  static const String baseUrl = kIsWeb
      ? 'http://127.0.0.1:8000/api/v1'
      : 'http://10.0.2.2:8000/api/v1';

  // Timeout configurations
  static const Duration connectTimeout = Duration(seconds: 30);
  static const Duration receiveTimeout = Duration(seconds: 30);

  // API Endpoints - No leading slashes to correctly append to baseUrl
  static const String auth = 'auth';
  static const String journal = 'journal';
  static const String finance = 'finance';
  static const String health = 'health';
  static const String insights = 'insights';
  static const String analytics = 'analytics';
  static const String career = 'career';
}
