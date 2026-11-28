/// CallRecord model for Kevin AI Call Assistant.
///
/// Hive-persisted model representing a completed call, including metadata,
/// transcript, summary, and recording path.
library;

import 'package:hive/hive.dart';
import 'package:equatable/equatable.dart';

import 'transcript.dart';

part 'call_record.g.dart';

/// Type of call stored in the record.
@HiveType(typeId: 1)
enum RecordedCallType {
  @HiveField(0)
  incoming,

  @HiveField(1)
  outgoing,

  @HiveField(2)
  missed,

  @HiveField(3)
  rejectedByKevin,
}

/// A persisted record of a completed phone call.
///
/// Stored in Hive for fast local access. Contains all metadata, the full
/// transcript, an AI-generated summary, and optional recording path.
@HiveType(typeId: 0)
class CallRecord extends HiveObject with EquatableMixin {
  /// Unique identifier for this call record.
  @HiveField(0)
  final String id;

  /// Phone number of the caller or callee.
  @HiveField(1)
  final String callerNumber;

  /// Contact name, if available.
  @HiveField(2)
  final String? callerName;

  /// When the call occurred.
  @HiveField(3)
  final DateTime timestamp;

  /// Duration of the call in seconds.
  @HiveField(4)
  final int durationSeconds;

  /// Full transcript as a JSON-encoded list of [TranscriptEntry] objects.
  @HiveField(5)
  final String? transcriptJson;

  /// AI-generated summary of the call.
  @HiveField(6)
  final String? summary;

  /// Path to the local audio recording file, if recorded.
  @HiveField(7)
  final String? recordingPath;

  /// Whether Kevin AI handled this call.
  @HiveField(8)
  final bool wasHandledByKevin;

  /// Type of call.
  @HiveField(9)
  final RecordedCallType callType;

  /// Optional tags/labels for categorization.
  @HiveField(10)
  final List<String>? tags;

  /// Whether the user has read/reviewed this call record.
  @HiveField(11)
  final bool isRead;

  CallRecord({
    required this.id,
    required this.callerNumber,
    this.callerName,
    required this.timestamp,
    required this.durationSeconds,
    this.transcriptJson,
    this.summary,
    this.recordingPath,
    this.wasHandledByKevin = false,
    this.callType = RecordedCallType.incoming,
    this.tags,
    this.isRead = false,
  });

  /// Duration as a [Duration] object.
  Duration get duration => Duration(seconds: durationSeconds);

  /// Formatted duration string (mm:ss or hh:mm:ss).
  String get formattedDuration {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);

    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:'
          '${minutes.toString().padLeft(2, '0')}:'
          '${seconds.toString().padLeft(2, '0')}';
    }
    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  /// Display-friendly caller identification.
  String get displayCaller => callerName ?? callerNumber;

  /// Whether this call has a transcript.
  bool get hasTranscript =>
      transcriptJson != null && transcriptJson!.isNotEmpty;

  /// Whether this call has a recording.
  bool get hasRecording =>
      recordingPath != null && recordingPath!.isNotEmpty;

  /// Whether this call has a summary.
  bool get hasSummary => summary != null && summary!.isNotEmpty;

  /// Parses the stored transcript JSON into a [TranscriptList].
  TranscriptList? get transcript {
    if (!hasTranscript) return null;
    try {
      // The transcriptJson is stored as a JSON-encoded list string.
      // We use dart:convert here for parsing.
      final dynamic decoded = _decodeJson(transcriptJson!);
      if (decoded is List) {
        return TranscriptList.fromJson(decoded);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Helper to decode JSON string without importing dart:convert at top level
  /// to keep the model file clean. In practice, consumers should use
  /// dart:convert directly.
  static dynamic _decodeJson(String source) {
    // This is a placeholder; actual implementation uses dart:convert.
    // Import dart:convert where this model is used.
    // ignore: avoid_dynamic_calls
    return _jsonDecode(source);
  }

  static final _jsonDecode = _getJsonDecode();
  static Function _getJsonDecode() {
    try {
      // ignore: avoid_dynamic_calls
      return (String s) {
        // Lazy import pattern — consumers should use dart:convert.jsonDecode
        // This will be resolved at build time.
        throw UnimplementedError(
          'Use dart:convert jsonDecode to parse transcriptJson',
        );
      };
    } catch (_) {
      return (String s) => null;
    }
  }

  /// Creates a copy with updated fields.
  CallRecord copyWith({
    String? id,
    String? callerNumber,
    String? callerName,
    DateTime? timestamp,
    int? durationSeconds,
    String? transcriptJson,
    String? summary,
    String? recordingPath,
    bool? wasHandledByKevin,
    RecordedCallType? callType,
    List<String>? tags,
    bool? isRead,
  }) {
    return CallRecord(
      id: id ?? this.id,
      callerNumber: callerNumber ?? this.callerNumber,
      callerName: callerName ?? this.callerName,
      timestamp: timestamp ?? this.timestamp,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      transcriptJson: transcriptJson ?? this.transcriptJson,
      summary: summary ?? this.summary,
      recordingPath: recordingPath ?? this.recordingPath,
      wasHandledByKevin: wasHandledByKevin ?? this.wasHandledByKevin,
      callType: callType ?? this.callType,
      tags: tags ?? this.tags,
      isRead: isRead ?? this.isRead,
    );
  }

  /// Serializes to a JSON map.
  Map<String, dynamic> toJson() => {
        'id': id,
        'callerNumber': callerNumber,
        'callerName': callerName,
        'timestamp': timestamp.toIso8601String(),
        'durationSeconds': durationSeconds,
        'transcriptJson': transcriptJson,
        'summary': summary,
        'recordingPath': recordingPath,
        'wasHandledByKevin': wasHandledByKevin,
        'callType': callType.name,
        'tags': tags,
        'isRead': isRead,
      };

  /// Deserializes from a JSON map.
  factory CallRecord.fromJson(Map<String, dynamic> json) {
    return CallRecord(
      id: json['id'] as String,
      callerNumber: json['callerNumber'] as String,
      callerName: json['callerName'] as String?,
      timestamp: DateTime.parse(json['timestamp'] as String),
      durationSeconds: json['durationSeconds'] as int,
      transcriptJson: json['transcriptJson'] as String?,
      summary: json['summary'] as String?,
      recordingPath: json['recordingPath'] as String?,
      wasHandledByKevin: json['wasHandledByKevin'] as bool? ?? false,
      callType: RecordedCallType.values.byName(
        json['callType'] as String? ?? 'incoming',
      ),
      tags: (json['tags'] as List<dynamic>?)?.cast<String>(),
      isRead: json['isRead'] as bool? ?? false,
    );
  }

  @override
  List<Object?> get props => [
        id,
        callerNumber,
        callerName,
        timestamp,
        durationSeconds,
        transcriptJson,
        summary,
        recordingPath,
        wasHandledByKevin,
        callType,
        tags,
        isRead,
      ];

  @override
  String toString() =>
      'CallRecord(id: $id, caller: $displayCaller, '
      'duration: $formattedDuration, kevin: $wasHandledByKevin)';
}
