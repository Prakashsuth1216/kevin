import 'package:flutter/material.dart';

/// App-wide constants for the Kevin AI Call Assistant.
class AppConstants {
  AppConstants._();

  // ── App Info ──────────────────────────────────────────────────────────────
  static const String appName = 'Kevin';
  static const String appTagline = 'Your AI Call Assistant';
  static const String appVersion = '1.0.0';

  // ── Colors ────────────────────────────────────────────────────────────────
  static const Color primaryBlue = Color(0xFF1A73E8);
  static const Color accentTeal = Color(0xFF00BFA5);
  static const Color kevinActive = Color(0xFF4CAF50);
  static const Color kevinSleeping = Color(0xFFFFC107);
  static const Color kevinHandling = Color(0xFF1A73E8);
  static const Color errorRed = Color(0xFFF44336);
  static const Color surfaceLight = Color(0xFFF8F9FA);
  static const Color surfaceDark = Color(0xFF1E1E2E);
  static const Color textPrimary = Color(0xFF202124);
  static const Color textSecondary = Color(0xFF5F6368);
  static const Color callerBubble = Color(0xFFE8EAED);
  static const Color kevinBubble = Color(0xFFD2E3FC);
  static const Color dividerColor = Color(0xFFDADCE0);

  // ── Kevin Defaults ────────────────────────────────────────────────────────
  static const double defaultAutoAnswerDelay = 15.0;
  static const double minAutoAnswerDelay = 5.0;
  static const double maxAutoAnswerDelay = 30.0;
  static const double defaultWakeWordSensitivity = 0.5;
  static const double defaultPitch = 1.0;
  static const double defaultSpeed = 1.0;
  static const String defaultWakeWord = 'Hey Kevin';
  static const String defaultGreeting =
      "Hi! This is Kevin, {name}'s AI assistant. They can't take your call right now. How can I help you?";
  static const String defaultLanguage = 'en-US';

  // ── Voice Presets ─────────────────────────────────────────────────────────
  static const Map<String, Map<String, double>> voicePresets = {
    'Professional': {'pitch': 0.9, 'speed': 0.95},
    'Friendly': {'pitch': 1.1, 'speed': 1.05},
    'Casual': {'pitch': 1.0, 'speed': 1.1},
  };

  // ── Supported Languages ───────────────────────────────────────────────────
  static const List<Map<String, String>> supportedLanguages = [
    {'code': 'en-US', 'name': 'English (US)'},
    {'code': 'en-GB', 'name': 'English (UK)'},
    {'code': 'en-IN', 'name': 'English (India)'},
    {'code': 'hi-IN', 'name': 'Hindi'},
    {'code': 'hinglish', 'name': 'Hinglish'},
  ];

  // ── Route Names ───────────────────────────────────────────────────────────
  static const String routeHome = '/';
  static const String routeHistory = '/history';
  static const String routeCallDetail = '/history/:id';
  static const String routeSettings = '/settings';
  static const String routeVoiceSettings = '/settings/voice';
  static const String routeAutoAnswer = '/settings/auto-answer';
  static const String routeWakeWord = '/settings/wake-word';
  static const String routeOnboarding = '/onboarding';

  // ── Hive Box Names ────────────────────────────────────────────────────────
  static const String hiveCallRecords = 'call_records';
  static const String hiveSettings = 'settings';

  // ── Animation Durations ───────────────────────────────────────────────────
  static const Duration pulseAnimationDuration = Duration(milliseconds: 1500);
  static const Duration fadeAnimationDuration = Duration(milliseconds: 300);
  static const Duration pageTransitionDuration = Duration(milliseconds: 350);

  // ── Misc ──────────────────────────────────────────────────────────────────
  static const int recentCallsLimit = 5;
  static const int maxTranscriptContext = 20;
  static const double kevinAvatarSize = 120.0;
  static const double kevinAvatarSizeSmall = 48.0;
}

/// Kevin status enum used across the app.
enum KevinStatus {
  active,
  sleeping,
  handlingCall,
  disabled,
}

/// Call filter enum.
enum CallFilter {
  all,
  kevinHandled,
  missed,
}

/// Extension on KevinStatus for display helpers.
extension KevinStatusExtension on KevinStatus {
  String get label {
    switch (this) {
      case KevinStatus.active:
        return 'Active';
      case KevinStatus.sleeping:
        return 'Sleeping';
      case KevinStatus.handlingCall:
        return 'Handling Call';
      case KevinStatus.disabled:
        return 'Disabled';
    }
  }

  String get emoji {
    switch (this) {
      case KevinStatus.active:
        return '🟢';
      case KevinStatus.sleeping:
        return '💤';
      case KevinStatus.handlingCall:
        return '📞';
      case KevinStatus.disabled:
        return '⚫';
    }
  }

  Color get color {
    switch (this) {
      case KevinStatus.active:
        return AppConstants.kevinActive;
      case KevinStatus.sleeping:
        return AppConstants.kevinSleeping;
      case KevinStatus.handlingCall:
        return AppConstants.kevinHandling;
      case KevinStatus.disabled:
        return AppConstants.textSecondary;
    }
  }
}
