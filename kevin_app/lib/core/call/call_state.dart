/// Call state models for Kevin AI Call Assistant.
///
/// Defines the call lifecycle states, call metadata, and event models
/// used throughout the call handling system.
library;

import 'package:equatable/equatable.dart';

/// Represents the current state of a phone call in the system.
enum CallState {
  /// No active call.
  idle,

  /// Phone is ringing with an incoming call.
  ringing,

  /// User has answered and is actively on the call.
  active,

  /// Kevin AI has taken over the call.
  kevinActive,

  /// Call is on hold.
  held,

  /// Call has ended.
  ended,
}

/// Extension on [CallState] providing convenience getters.
extension CallStateX on CallState {
  /// Whether there is any active or ringing call.
  bool get isInProgress =>
      this == CallState.ringing ||
      this == CallState.active ||
      this == CallState.kevinActive ||
      this == CallState.held;

  /// Whether Kevin AI is currently handling the call.
  bool get isKevinHandling => this == CallState.kevinActive;

  /// Whether the call can be answered (only when ringing).
  bool get canAnswer => this == CallState.ringing;

  /// Human-readable display name.
  String get displayName {
    switch (this) {
      case CallState.idle:
        return 'Idle';
      case CallState.ringing:
        return 'Ringing';
      case CallState.active:
        return 'Active';
      case CallState.kevinActive:
        return 'Kevin Active';
      case CallState.held:
        return 'On Hold';
      case CallState.ended:
        return 'Ended';
    }
  }
}

/// The type of call (incoming vs outgoing).
enum CallType {
  incoming,
  outgoing,
  missed,
  rejectedByKevin,
}

/// Metadata about a phone call.
class CallInfo extends Equatable {
  /// Unique identifier for this call session.
  final String callId;

  /// The phone number of the caller/callee.
  final String callerNumber;

  /// Display name of the caller (from contacts or caller ID).
  final String? callerName;

  /// When the call started ringing / was initiated.
  final DateTime timestamp;

  /// Duration of the call so far. Updated during the call.
  final Duration duration;

  /// Type of call.
  final CallType callType;

  /// Whether Kevin handled (or is handling) this call.
  final bool handledByKevin;

  const CallInfo({
    required this.callId,
    required this.callerNumber,
    this.callerName,
    required this.timestamp,
    this.duration = Duration.zero,
    this.callType = CallType.incoming,
    this.handledByKevin = false,
  });

  /// Creates a copy with updated fields.
  CallInfo copyWith({
    String? callId,
    String? callerNumber,
    String? callerName,
    DateTime? timestamp,
    Duration? duration,
    CallType? callType,
    bool? handledByKevin,
  }) {
    return CallInfo(
      callId: callId ?? this.callId,
      callerNumber: callerNumber ?? this.callerNumber,
      callerName: callerName ?? this.callerName,
      timestamp: timestamp ?? this.timestamp,
      duration: duration ?? this.duration,
      callType: callType ?? this.callType,
      handledByKevin: handledByKevin ?? this.handledByKevin,
    );
  }

  /// Display-friendly caller identification.
  String get displayCaller => callerName ?? callerNumber;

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

  Map<String, dynamic> toJson() => {
        'callId': callId,
        'callerNumber': callerNumber,
        'callerName': callerName,
        'timestamp': timestamp.toIso8601String(),
        'duration': duration.inSeconds,
        'callType': callType.name,
        'handledByKevin': handledByKevin,
      };

  factory CallInfo.fromJson(Map<String, dynamic> json) => CallInfo(
        callId: json['callId'] as String,
        callerNumber: json['callerNumber'] as String,
        callerName: json['callerName'] as String?,
        timestamp: DateTime.parse(json['timestamp'] as String),
        duration: Duration(seconds: json['duration'] as int),
        callType: CallType.values.byName(json['callType'] as String),
        handledByKevin: json['handledByKevin'] as bool? ?? false,
      );

  @override
  List<Object?> get props => [
        callId,
        callerNumber,
        callerName,
        timestamp,
        duration,
        callType,
        handledByKevin,
      ];

  @override
  String toString() =>
      'CallInfo(callId: $callId, caller: $displayCaller, state: $callType)';
}

/// Represents a state transition event in the call lifecycle.
class CallEvent extends Equatable {
  /// The previous call state.
  final CallState previousState;

  /// The new call state.
  final CallState currentState;

  /// Metadata about the call.
  final CallInfo callInfo;

  /// When this event occurred.
  final DateTime eventTimestamp;

  /// Optional reason or trigger for the state change.
  final String? reason;

  CallEvent({
    required this.previousState,
    required this.currentState,
    required this.callInfo,
    DateTime? eventTimestamp,
    this.reason,
  }) : eventTimestamp = eventTimestamp ?? DateTime.now();

  /// Whether this event represents Kevin taking over.
  bool get isKevinTakeover =>
      previousState != CallState.kevinActive &&
      currentState == CallState.kevinActive;

  /// Whether this event represents a call ending.
  bool get isCallEnded => currentState == CallState.ended;

  /// Whether this event represents a new incoming call.
  bool get isNewCall =>
      previousState == CallState.idle && currentState == CallState.ringing;

  Map<String, dynamic> toJson() => {
        'previousState': previousState.name,
        'currentState': currentState.name,
        'callInfo': callInfo.toJson(),
        'eventTimestamp': eventTimestamp.toIso8601String(),
        'reason': reason,
      };

  factory CallEvent.fromJson(Map<String, dynamic> json) => CallEvent(
        previousState:
            CallState.values.byName(json['previousState'] as String),
        currentState: CallState.values.byName(json['currentState'] as String),
        callInfo: CallInfo.fromJson(json['callInfo'] as Map<String, dynamic>),
        eventTimestamp: DateTime.parse(json['eventTimestamp'] as String),
        reason: json['reason'] as String?,
      );

  @override
  List<Object?> get props => [
        previousState,
        currentState,
        callInfo,
        eventTimestamp,
        reason,
      ];

  @override
  String toString() =>
      'CallEvent($previousState → $currentState, caller: ${callInfo.displayCaller})';
}
