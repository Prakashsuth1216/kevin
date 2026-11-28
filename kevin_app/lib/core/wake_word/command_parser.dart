/// CommandParser for Kevin AI Call Assistant.
///
/// Parses voice commands spoken after the "Hey Kevin" wake word
/// into structured [KevinCommand] values with optional parameters.
library;

import 'package:flutter/foundation.dart';

/// Recognized voice commands for Kevin.
enum KevinCommand {
  /// Show the call history list.
  showCalls,

  /// Let Kevin handle the next incoming call.
  handleNextCall,

  /// Read the summary of the last/specified call.
  readSummary,

  /// Put Kevin's wake word engine to sleep.
  goToSleep,

  /// Open the settings screen.
  settings,

  /// Answer the current ringing call.
  answerCall,

  /// Reject the current ringing call.
  rejectCall,

  /// End the current active call.
  endCall,

  /// Read the last message/transcript.
  readLastMessage,

  /// Tell Kevin's status.
  status,

  /// Unknown or unrecognized command.
  unknown,
}

/// Extension on [KevinCommand] for display helpers.
extension KevinCommandX on KevinCommand {
  /// Human-readable display name.
  String get displayName {
    switch (this) {
      case KevinCommand.showCalls:
        return 'Show Calls';
      case KevinCommand.handleNextCall:
        return 'Handle Next Call';
      case KevinCommand.readSummary:
        return 'Read Summary';
      case KevinCommand.goToSleep:
        return 'Go to Sleep';
      case KevinCommand.settings:
        return 'Settings';
      case KevinCommand.answerCall:
        return 'Answer Call';
      case KevinCommand.rejectCall:
        return 'Reject Call';
      case KevinCommand.endCall:
        return 'End Call';
      case KevinCommand.readLastMessage:
        return 'Read Last Message';
      case KevinCommand.status:
        return 'Status';
      case KevinCommand.unknown:
        return 'Unknown';
    }
  }

  /// Spoken confirmation Kevin should say before executing this command.
  String get confirmation {
    switch (this) {
      case KevinCommand.showCalls:
        return 'Opening your call history.';
      case KevinCommand.handleNextCall:
        return 'Got it, I\'ll handle the next call.';
      case KevinCommand.readSummary:
        return 'Reading the call summary.';
      case KevinCommand.goToSleep:
        return 'Going to sleep. Say Hey Kevin to wake me up.';
      case KevinCommand.settings:
        return 'Opening settings.';
      case KevinCommand.answerCall:
        return 'Answering the call.';
      case KevinCommand.rejectCall:
        return 'Rejecting the call.';
      case KevinCommand.endCall:
        return 'Ending the call.';
      case KevinCommand.readLastMessage:
        return 'Reading the last message.';
      case KevinCommand.status:
        return 'Here\'s my current status.';
      case KevinCommand.unknown:
        return 'Sorry, I didn\'t understand that command.';
    }
  }
}

/// Result of parsing a voice command, including the matched command
/// and any extracted parameters.
class ParsedCommand {
  /// The recognized command.
  final KevinCommand command;

  /// Optional parameters extracted from the spoken text.
  /// E.g., {"callId": "123"} for "read summary of call 123".
  final Map<String, String> parameters;

  /// The raw input text that was parsed.
  final String rawInput;

  /// Confidence of the parse match (0.0 – 1.0).
  final double confidence;

  const ParsedCommand({
    required this.command,
    this.parameters = const {},
    required this.rawInput,
    this.confidence = 1.0,
  });

  /// Whether this was a recognized command.
  bool get isRecognized => command != KevinCommand.unknown;

  @override
  String toString() =>
      'ParsedCommand(${command.displayName}, '
      'confidence: ${confidence.toStringAsFixed(2)}, '
      'params: $parameters)';
}

/// Parses voice command text into structured [KevinCommand] values.
///
/// The parser normalizes input text and matches it against a set of
/// known command patterns using keyword matching. It supports both
/// exact phrases and fuzzy matching via keyword groups.
class CommandParser {
  /// Command patterns: each maps a set of trigger phrases/keywords
  /// to a [KevinCommand].
  static const List<_CommandPattern> _patterns = [
    // Show calls
    _CommandPattern(
      command: KevinCommand.showCalls,
      exactPhrases: [
        'show calls',
        'show my calls',
        'call history',
        'show call history',
        'my calls',
        'recent calls',
        'show recent calls',
        'list calls',
      ],
      keywords: ['show', 'calls'],
    ),

    // Handle next call
    _CommandPattern(
      command: KevinCommand.handleNextCall,
      exactPhrases: [
        'handle next call',
        'handle the next call',
        'take the next call',
        'answer next call',
        'get the next call',
        'pick up next call',
      ],
      keywords: ['handle', 'next', 'call'],
    ),

    // Read summary
    _CommandPattern(
      command: KevinCommand.readSummary,
      exactPhrases: [
        'read summary',
        'read the summary',
        'call summary',
        'read call summary',
        'summarize',
        'what happened',
        'what did they say',
        'summary',
      ],
      keywords: ['read', 'summary'],
    ),

    // Go to sleep
    _CommandPattern(
      command: KevinCommand.goToSleep,
      exactPhrases: [
        'go to sleep',
        'sleep',
        'stop listening',
        'shut down',
        'deactivate',
        'turn off',
        'good night',
      ],
      keywords: ['sleep'],
    ),

    // Settings
    _CommandPattern(
      command: KevinCommand.settings,
      exactPhrases: [
        'settings',
        'open settings',
        'go to settings',
        'preferences',
        'configuration',
        'config',
      ],
      keywords: ['settings'],
    ),

    // Answer call
    _CommandPattern(
      command: KevinCommand.answerCall,
      exactPhrases: [
        'answer call',
        'answer the call',
        'pick up',
        'pick up the call',
        'accept call',
        'answer',
      ],
      keywords: ['answer', 'call'],
    ),

    // Reject call
    _CommandPattern(
      command: KevinCommand.rejectCall,
      exactPhrases: [
        'reject call',
        'reject the call',
        'decline call',
        'decline',
        'ignore call',
        'hang up',
        'don\'t answer',
      ],
      keywords: ['reject', 'call'],
    ),

    // End call
    _CommandPattern(
      command: KevinCommand.endCall,
      exactPhrases: [
        'end call',
        'end the call',
        'hang up',
        'disconnect',
        'stop the call',
        'finish call',
      ],
      keywords: ['end', 'call'],
    ),

    // Read last message
    _CommandPattern(
      command: KevinCommand.readLastMessage,
      exactPhrases: [
        'read last message',
        'last message',
        'read the last message',
        'what was the last message',
        'repeat last message',
      ],
      keywords: ['last', 'message'],
    ),

    // Status
    _CommandPattern(
      command: KevinCommand.status,
      exactPhrases: [
        'status',
        'what\'s your status',
        'how are you',
        'are you there',
        'kevin status',
      ],
      keywords: ['status'],
    ),
  ];

  /// Parses a voice command string into a structured [ParsedCommand].
  ///
  /// The input text is normalized (lowercased, trimmed, punctuation removed)
  /// before matching against known patterns.
  ///
  /// Returns a [ParsedCommand] with [KevinCommand.unknown] if no match.
  static ParsedCommand parse(String input) {
    final normalized = _normalize(input);

    if (normalized.isEmpty) {
      return ParsedCommand(
        command: KevinCommand.unknown,
        rawInput: input,
        confidence: 0.0,
      );
    }

    // Try exact phrase match first (highest confidence).
    for (final pattern in _patterns) {
      for (final phrase in pattern.exactPhrases) {
        if (normalized == phrase || normalized.contains(phrase)) {
          return ParsedCommand(
            command: pattern.command,
            rawInput: input,
            confidence: normalized == phrase ? 1.0 : 0.9,
            parameters: _extractParameters(normalized, pattern.command),
          );
        }
      }
    }

    // Try keyword match (lower confidence).
    for (final pattern in _patterns) {
      if (pattern.keywords.isNotEmpty) {
        final matchedKeywords =
            pattern.keywords.where((kw) => normalized.contains(kw)).length;
        final matchRatio = matchedKeywords / pattern.keywords.length;

        if (matchRatio >= 0.7) {
          return ParsedCommand(
            command: pattern.command,
            rawInput: input,
            confidence: 0.5 + (matchRatio * 0.3),
            parameters: _extractParameters(normalized, pattern.command),
          );
        }
      }
    }

    // No match found.
    return ParsedCommand(
      command: KevinCommand.unknown,
      rawInput: input,
      confidence: 0.0,
    );
  }

  /// Normalizes input text for matching.
  static String _normalize(String input) {
    return input
        .toLowerCase()
        .trim()
        .replaceAll(RegExp(r'[^\w\s]'), '')
        .replaceAll(RegExp(r'\s+'), ' ');
  }

  /// Extracts command-specific parameters from the input text.
  static Map<String, String> _extractParameters(
    String normalized,
    KevinCommand command,
  ) {
    final params = <String, String>{};

    switch (command) {
      case KevinCommand.readSummary:
        // Try to extract a call number/identifier.
        // "read summary of call 3" → {"callIndex": "3"}
        final callNumberMatch = RegExp(r'call\s+(\d+)').firstMatch(normalized);
        if (callNumberMatch != null) {
          params['callIndex'] = callNumberMatch.group(1)!;
        }

        // "read summary of last call" → {"relative": "last"}
        if (normalized.contains('last')) {
          params['relative'] = 'last';
        }
        break;

      case KevinCommand.showCalls:
        // "show calls from today" → {"filter": "today"}
        if (normalized.contains('today')) {
          params['filter'] = 'today';
        } else if (normalized.contains('yesterday')) {
          params['filter'] = 'yesterday';
        } else if (normalized.contains('this week')) {
          params['filter'] = 'thisWeek';
        }
        break;

      default:
        break;
    }

    return params;
  }

  /// Returns all available commands and their trigger phrases for help/debug.
  static Map<KevinCommand, List<String>> get availableCommands {
    return {
      for (final pattern in _patterns)
        pattern.command: pattern.exactPhrases,
    };
  }

  /// Checks if the input contains a potential command (quick pre-filter).
  static bool mightBeCommand(String input) {
    final normalized = _normalize(input);
    if (normalized.length < 3) return false;

    // Check if any keyword from any pattern appears in the input.
    for (final pattern in _patterns) {
      for (final keyword in pattern.keywords) {
        if (normalized.contains(keyword)) return true;
      }
    }
    return false;
  }
}

/// Internal pattern definition for command matching.
class _CommandPattern {
  final KevinCommand command;
  final List<String> exactPhrases;
  final List<String> keywords;

  const _CommandPattern({
    required this.command,
    required this.exactPhrases,
    this.keywords = const [],
  });
}
