import 'package:intl/intl.dart';

/// Utility class for formatting dates, durations, and phone numbers.
class Formatters {
  Formatters._();

  // ── Date Formatting ───────────────────────────────────────────────────────

  /// Returns a human-friendly relative date string.
  /// "Today", "Yesterday", "Monday", "Nov 25", "Nov 25, 2025"
  static String relativeDate(DateTime dateTime) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final date = DateTime(dateTime.year, dateTime.month, dateTime.day);
    final diff = today.difference(date).inDays;

    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    if (diff < 7) return DateFormat('EEEE').format(dateTime); // e.g. "Monday"
    if (dateTime.year == now.year) return DateFormat('MMM d').format(dateTime);
    return DateFormat('MMM d, yyyy').format(dateTime);
  }

  /// Returns a date group key for grouping calls in history.
  static String dateGroupKey(DateTime dateTime) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final date = DateTime(dateTime.year, dateTime.month, dateTime.day);
    final diff = today.difference(date).inDays;

    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    if (diff < 7) return 'This Week';
    if (diff < 30) return 'This Month';
    return DateFormat('MMMM yyyy').format(dateTime);
  }

  /// Formats time as "2:30 PM".
  static String time(DateTime dateTime) {
    return DateFormat('h:mm a').format(dateTime);
  }

  /// Formats full date and time: "Nov 25, 2026 at 2:30 PM".
  static String fullDateTime(DateTime dateTime) {
    return DateFormat("MMM d, yyyy 'at' h:mm a").format(dateTime);
  }

  /// Formats just the date: "November 25, 2026".
  static String fullDate(DateTime dateTime) {
    return DateFormat('MMMM d, yyyy').format(dateTime);
  }

  // ── Duration Formatting ───────────────────────────────────────────────────

  /// Formats a Duration to "1m 23s", "45s", or "1h 2m 3s".
  static String duration(Duration dur) {
    if (dur.inHours > 0) {
      final m = dur.inMinutes.remainder(60);
      final s = dur.inSeconds.remainder(60);
      return '${dur.inHours}h ${m}m ${s}s';
    }
    if (dur.inMinutes > 0) {
      final s = dur.inSeconds.remainder(60);
      return '${dur.inMinutes}m ${s}s';
    }
    return '${dur.inSeconds}s';
  }

  /// Formats duration in seconds to a readable string.
  static String durationFromSeconds(int seconds) {
    return duration(Duration(seconds: seconds));
  }

  /// Formats a slider value as "15 seconds".
  static String delaySlider(double value) {
    final secs = value.round();
    return '$secs second${secs == 1 ? '' : 's'}';
  }

  // ── Phone Number Formatting ───────────────────────────────────────────────

  /// Formats a phone number for display.
  /// Handles 10-digit Indian numbers: "98765 43210"
  /// Handles numbers with country code: "+91 98765 43210"
  static String phoneNumber(String number) {
    // Strip non-digit characters except leading +
    final cleaned = number.replaceAll(RegExp(r'[^\d+]'), '');

    if (cleaned.startsWith('+91') && cleaned.length == 13) {
      final digits = cleaned.substring(3);
      return '+91 ${digits.substring(0, 5)} ${digits.substring(5)}';
    }

    if (cleaned.startsWith('+1') && cleaned.length == 12) {
      final digits = cleaned.substring(2);
      return '+1 (${digits.substring(0, 3)}) ${digits.substring(3, 6)}-${digits.substring(6)}';
    }

    if (cleaned.length == 10) {
      return '${cleaned.substring(0, 5)} ${cleaned.substring(5)}';
    }

    // Fallback: return as-is
    return number;
  }

  /// Returns initials from a name, e.g., "Rahul Sharma" → "RS".
  static String initials(String name) {
    if (name.isEmpty) return '?';
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return '${parts[0][0]}${parts.last[0]}'.toUpperCase();
  }

  /// Truncates text with ellipsis if longer than [maxLength].
  static String truncate(String text, {int maxLength = 60}) {
    if (text.length <= maxLength) return text;
    return '${text.substring(0, maxLength)}…';
  }
}
