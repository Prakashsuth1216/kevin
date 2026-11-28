/// Transcript models for Kevin AI Call Assistant.
///
/// Represents individual transcript entries (speaker + message) and provides
/// a helper class for managing a list of transcript entries.
library;

import 'package:equatable/equatable.dart';
import 'package:hive/hive.dart';

part 'transcript.g.dart';

/// Identifies who is speaking in a transcript entry.
@HiveType(typeId: 2)
enum Speaker {
  @HiveField(0)
  kevin,

  @HiveField(1)
  caller,

  @HiveField(2)
  system,
}

/// Extension on [Speaker] for display helpers.
extension SpeakerX on Speaker {
  String get displayName {
    switch (this) {
      case Speaker.kevin:
        return 'Kevin';
      case Speaker.caller:
        return 'Caller';
      case Speaker.system:
        return 'System';
    }
  }

  String get jsonValue => name;

  static Speaker fromString(String value) {
    return Speaker.values.firstWhere(
      (s) => s.name == value,
      orElse: () => Speaker.system,
    );
  }
}

/// A single entry in a call transcript.
@HiveType(typeId: 3)
class TranscriptEntry extends Equatable {
  /// Who said this message.
  @HiveField(0)
  final Speaker speaker;

  /// The spoken/transcribed message text.
  @HiveField(1)
  final String message;

  /// When this message was spoken.
  @HiveField(2)
  final DateTime timestamp;

  /// Confidence score from STT (0.0 – 1.0), if available.
  @HiveField(3)
  final double? confidence;

  const TranscriptEntry({
    required this.speaker,
    required this.message,
    required this.timestamp,
    this.confidence,
  });

  /// Creates a Kevin (AI) transcript entry.
  factory TranscriptEntry.kevin(String message, {DateTime? timestamp}) {
    return TranscriptEntry(
      speaker: Speaker.kevin,
      message: message,
      timestamp: timestamp ?? DateTime.now(),
    );
  }

  /// Creates a caller transcript entry.
  factory TranscriptEntry.caller(
    String message, {
    DateTime? timestamp,
    double? confidence,
  }) {
    return TranscriptEntry(
      speaker: Speaker.caller,
      message: message,
      timestamp: timestamp ?? DateTime.now(),
      confidence: confidence,
    );
  }

  /// Creates a system transcript entry (e.g. "Call started").
  factory TranscriptEntry.system(String message, {DateTime? timestamp}) {
    return TranscriptEntry(
      speaker: Speaker.system,
      message: message,
      timestamp: timestamp ?? DateTime.now(),
    );
  }

  /// Serializes to JSON map.
  Map<String, dynamic> toJson() => {
        'speaker': speaker.jsonValue,
        'message': message,
        'timestamp': timestamp.toIso8601String(),
        if (confidence != null) 'confidence': confidence,
      };

  /// Deserializes from JSON map.
  factory TranscriptEntry.fromJson(Map<String, dynamic> json) {
    return TranscriptEntry(
      speaker: SpeakerX.fromString(json['speaker'] as String),
      message: json['message'] as String,
      timestamp: DateTime.parse(json['timestamp'] as String),
      confidence: (json['confidence'] as num?)?.toDouble(),
    );
  }

  /// Creates a copy with updated fields.
  TranscriptEntry copyWith({
    Speaker? speaker,
    String? message,
    DateTime? timestamp,
    double? confidence,
  }) {
    return TranscriptEntry(
      speaker: speaker ?? this.speaker,
      message: message ?? this.message,
      timestamp: timestamp ?? this.timestamp,
      confidence: confidence ?? this.confidence,
    );
  }

  /// Formatted timestamp for display (HH:mm:ss).
  String get formattedTime {
    return '${timestamp.hour.toString().padLeft(2, '0')}:'
        '${timestamp.minute.toString().padLeft(2, '0')}:'
        '${timestamp.second.toString().padLeft(2, '0')}';
  }

  @override
  List<Object?> get props => [speaker, message, timestamp, confidence];

  @override
  String toString() =>
      '[${formattedTime}] ${speaker.displayName}: $message';
}

/// Helper class for managing a list of transcript entries.
///
/// Provides convenience methods for building, querying, and serializing
/// a full call transcript.
class TranscriptList {
  final List<TranscriptEntry> _entries;

  /// Creates a [TranscriptList] from an optional initial list.
  TranscriptList([List<TranscriptEntry>? entries])
      : _entries = List<TranscriptEntry>.from(entries ?? []);

  /// Creates from a JSON list.
  factory TranscriptList.fromJson(List<dynamic> json) {
    return TranscriptList(
      json
          .map((e) => TranscriptEntry.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  /// Serializes all entries to a JSON list.
  List<Map<String, dynamic>> toJson() =>
      _entries.map((e) => e.toJson()).toList();

  /// All entries in chronological order.
  List<TranscriptEntry> get entries => List.unmodifiable(_entries);

  /// Number of entries.
  int get length => _entries.length;

  /// Whether the transcript is empty.
  bool get isEmpty => _entries.isEmpty;

  /// Whether the transcript is not empty.
  bool get isNotEmpty => _entries.isNotEmpty;

  /// Adds a new entry to the transcript.
  void add(TranscriptEntry entry) {
    _entries.add(entry);
  }

  /// Adds a Kevin message to the transcript.
  void addKevinMessage(String message) {
    _entries.add(TranscriptEntry.kevin(message));
  }

  /// Adds a caller message to the transcript.
  void addCallerMessage(String message, {double? confidence}) {
    _entries.add(TranscriptEntry.caller(message, confidence: confidence));
  }

  /// Adds a system message to the transcript.
  void addSystemMessage(String message) {
    _entries.add(TranscriptEntry.system(message));
  }

  /// Returns all entries from a specific speaker.
  List<TranscriptEntry> bySpeaker(Speaker speaker) {
    return _entries.where((e) => e.speaker == speaker).toList();
  }

  /// Returns the last entry, or null if empty.
  TranscriptEntry? get last => _entries.isEmpty ? null : _entries.last;

  /// Returns the first entry, or null if empty.
  TranscriptEntry? get first => _entries.isEmpty ? null : _entries.first;

  /// Returns the total duration of the transcript (first to last entry).
  Duration get totalDuration {
    if (_entries.length < 2) return Duration.zero;
    return _entries.last.timestamp.difference(_entries.first.timestamp);
  }

  /// Clears all entries.
  void clear() => _entries.clear();

  /// Generates a plain-text representation of the transcript.
  String toPlainText() {
    return _entries.map((e) => e.toString()).join('\n');
  }

  /// Returns a formatted summary string with entry count and duration.
  String get summaryInfo {
    final kevinCount = bySpeaker(Speaker.kevin).length;
    final callerCount = bySpeaker(Speaker.caller).length;
    return 'Transcript: $length entries '
        '(Kevin: $kevinCount, Caller: $callerCount), '
        'Duration: ${totalDuration.inSeconds}s';
  }

  @override
  String toString() => 'TranscriptList(${_entries.length} entries)';
}
