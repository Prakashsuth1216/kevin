/// Platform channel bridge for native call APIs.
///
/// Provides a Dart interface to native Android/iOS telephony APIs via
/// platform channels. Handles answering, rejecting, and ending calls,
/// and exposes a stream of call state changes.
library;

import 'dart:async';

import 'package:flutter/services.dart';

import 'call_state.dart';

/// Bridge to native call handling APIs via platform channels.
///
/// Uses a [MethodChannel] for outbound commands (answer, reject, end)
/// and an [EventChannel] for inbound call state change events.
class CallHandler {
  static const String _methodChannelName = 'com.kevin.app/call_handler';
  static const String _eventChannelName = 'com.kevin.app/call_events';

  final MethodChannel _methodChannel;
  final EventChannel _eventChannel;

  /// Stream controller for call state changes.
  StreamController<CallEvent>? _callEventController;

  /// Subscription to the native event stream.
  StreamSubscription<dynamic>? _eventSubscription;

  /// Current call state.
  CallState _currentState = CallState.idle;

  /// Current call info, if any.
  CallInfo? _currentCallInfo;

  /// Whether the handler has been initialized.
  bool _isInitialized = false;

  CallHandler({
    MethodChannel? methodChannel,
    EventChannel? eventChannel,
  })  : _methodChannel = methodChannel ??
            const MethodChannel(_methodChannelName),
        _eventChannel = eventChannel ??
            const EventChannel(_eventChannelName);

  // ---------------------------------------------------------------------------
  // Getters
  // ---------------------------------------------------------------------------

  /// Current call state.
  CallState get currentState => _currentState;

  /// Current call info (null when idle).
  CallInfo? get currentCallInfo => _currentCallInfo;

  /// Whether the handler is initialized and listening for events.
  bool get isInitialized => _isInitialized;

  /// Whether there is an active call in progress.
  bool get hasActiveCall => _currentState.isInProgress;

  // ---------------------------------------------------------------------------
  // Initialization
  // ---------------------------------------------------------------------------

  /// Initializes the call handler and starts listening for native call events.
  ///
  /// Must be called before any other methods. Safe to call multiple times.
  Future<void> initialize() async {
    if (_isInitialized) return;

    _callEventController = StreamController<CallEvent>.broadcast();

    // Set up method channel handler for calls FROM native to Dart.
    _methodChannel.setMethodCallHandler(_handleNativeMethodCall);

    // Listen to the native event stream for call state changes.
    _eventSubscription = _eventChannel
        .receiveBroadcastStream()
        .listen(_handleNativeEvent, onError: _handleEventError);

    _isInitialized = true;
  }

  /// Shuts down the handler and releases resources.
  Future<void> dispose() async {
    _eventSubscription?.cancel();
    _eventSubscription = null;

    await _callEventController?.close();
    _callEventController = null;

    _isInitialized = false;
    _currentState = CallState.idle;
    _currentCallInfo = null;
  }

  // ---------------------------------------------------------------------------
  // Call State Stream
  // ---------------------------------------------------------------------------

  /// Stream of call state change events.
  ///
  /// Emits a [CallEvent] for every state transition (ringing → active,
  /// active → kevinActive, etc.).
  Stream<CallEvent> get onCallStateChanged {
    _ensureInitialized();
    return _callEventController!.stream;
  }

  // ---------------------------------------------------------------------------
  // Call Actions
  // ---------------------------------------------------------------------------

  /// Answers an incoming call.
  ///
  /// Throws [StateError] if there is no ringing call to answer.
  Future<void> answerCall() async {
    _ensureInitialized();
    if (!_currentState.canAnswer) {
      throw StateError(
        'Cannot answer call in state: $_currentState. '
        'Call must be in ringing state.',
      );
    }

    try {
      await _methodChannel.invokeMethod<void>('answerCall');
      _transitionTo(CallState.active, reason: 'User answered');
    } on PlatformException catch (e) {
      throw CallHandlerException('Failed to answer call: ${e.message}');
    }
  }

  /// Rejects an incoming call.
  ///
  /// Throws [StateError] if there is no ringing call to reject.
  Future<void> rejectCall() async {
    _ensureInitialized();
    if (_currentState != CallState.ringing) {
      throw StateError(
        'Cannot reject call in state: $_currentState. '
        'Call must be in ringing state.',
      );
    }

    try {
      await _methodChannel.invokeMethod<void>('rejectCall');
      _transitionTo(CallState.ended, reason: 'User rejected');
    } on PlatformException catch (e) {
      throw CallHandlerException('Failed to reject call: ${e.message}');
    }
  }

  /// Ends an active or Kevin-active call.
  ///
  /// Throws [StateError] if there is no active call to end.
  Future<void> endCall() async {
    _ensureInitialized();
    if (!_currentState.isInProgress) {
      throw StateError(
        'Cannot end call in state: $_currentState. '
        'No active call.',
      );
    }

    try {
      await _methodChannel.invokeMethod<void>('endCall');
      _transitionTo(CallState.ended, reason: 'Call ended');
    } on PlatformException catch (e) {
      throw CallHandlerException('Failed to end call: ${e.message}');
    }
  }

  /// Puts the current call on hold.
  Future<void> holdCall() async {
    _ensureInitialized();
    if (_currentState != CallState.active &&
        _currentState != CallState.kevinActive) {
      throw StateError('Cannot hold call in state: $_currentState');
    }

    try {
      await _methodChannel.invokeMethod<void>('holdCall');
      _transitionTo(CallState.held, reason: 'Call put on hold');
    } on PlatformException catch (e) {
      throw CallHandlerException('Failed to hold call: ${e.message}');
    }
  }

  /// Resumes a held call.
  Future<void> resumeCall() async {
    _ensureInitialized();
    if (_currentState != CallState.held) {
      throw StateError('Cannot resume call in state: $_currentState');
    }

    try {
      await _methodChannel.invokeMethod<void>('resumeCall');
      _transitionTo(CallState.active, reason: 'Call resumed');
    } on PlatformException catch (e) {
      throw CallHandlerException('Failed to resume call: ${e.message}');
    }
  }

  /// Transitions to Kevin-active state (AI takes over the call).
  ///
  /// Called by [CallManager] when Kevin begins handling the call.
  Future<void> activateKevin() async {
    _ensureInitialized();
    if (_currentState != CallState.active &&
        _currentState != CallState.ringing) {
      throw StateError(
        'Cannot activate Kevin in state: $_currentState. '
        'Call must be active or ringing.',
      );
    }

    // If ringing, answer first.
    if (_currentState == CallState.ringing) {
      try {
        await _methodChannel.invokeMethod<void>('answerCall');
      } on PlatformException catch (e) {
        throw CallHandlerException(
          'Failed to answer call for Kevin: ${e.message}',
        );
      }
    }

    _transitionTo(CallState.kevinActive, reason: 'Kevin AI activated');
  }

  /// Sends DTMF tones during an active call.
  Future<void> sendDtmf(String digits) async {
    _ensureInitialized();
    if (!_currentState.isInProgress) {
      throw StateError('No active call to send DTMF');
    }

    try {
      await _methodChannel.invokeMethod<void>('sendDtmf', {'digits': digits});
    } on PlatformException catch (e) {
      throw CallHandlerException('Failed to send DTMF: ${e.message}');
    }
  }

  /// Toggles speaker/earpiece.
  Future<void> toggleSpeaker(bool enabled) async {
    _ensureInitialized();
    try {
      await _methodChannel.invokeMethod<void>(
        'toggleSpeaker',
        {'enabled': enabled},
      );
    } on PlatformException catch (e) {
      throw CallHandlerException('Failed to toggle speaker: ${e.message}');
    }
  }

  /// Toggles microphone mute.
  Future<void> toggleMute(bool muted) async {
    _ensureInitialized();
    try {
      await _methodChannel.invokeMethod<void>(
        'toggleMute',
        {'muted': muted},
      );
    } on PlatformException catch (e) {
      throw CallHandlerException('Failed to toggle mute: ${e.message}');
    }
  }

  // ---------------------------------------------------------------------------
  // Internal: Native Event Handling
  // ---------------------------------------------------------------------------

  /// Handles method calls from native code to Dart.
  Future<dynamic> _handleNativeMethodCall(MethodCall call) async {
    switch (call.method) {
      case 'onIncomingCall':
        final args = call.arguments as Map<dynamic, dynamic>;
        _handleIncomingCall(args);
        return null;

      case 'onCallDisconnected':
        _transitionTo(CallState.ended, reason: 'Remote disconnected');
        return null;

      default:
        throw MissingPluginException(
          'No handler for method: ${call.method}',
        );
    }
  }

  /// Handles events from the native event stream.
  void _handleNativeEvent(dynamic event) {
    if (event is! Map) return;

    final eventMap = Map<String, dynamic>.from(event);
    final stateStr = eventMap['state'] as String?;
    final callerNumber = eventMap['callerNumber'] as String?;
    final callerName = eventMap['callerName'] as String?;

    if (stateStr == null) return;

    switch (stateStr) {
      case 'ringing':
        if (callerNumber != null) {
          _handleIncomingCall({
            'callerNumber': callerNumber,
            'callerName': callerName,
          });
        }
        break;

      case 'offhook':
      case 'active':
        if (_currentState == CallState.ringing) {
          _transitionTo(CallState.active, reason: 'Call answered externally');
        }
        break;

      case 'idle':
      case 'disconnected':
        if (_currentState.isInProgress) {
          _transitionTo(CallState.ended, reason: 'Call disconnected');
        }
        break;
    }
  }

  /// Handles errors from the native event stream.
  void _handleEventError(Object error) {
    _callEventController?.addError(
      CallHandlerException('Native event stream error: $error'),
    );
  }

  /// Processes an incoming call event from native.
  void _handleIncomingCall(Map<dynamic, dynamic> args) {
    final callerNumber = args['callerNumber'] as String? ?? 'Unknown';
    final callerName = args['callerName'] as String?;

    _currentCallInfo = CallInfo(
      callId: DateTime.now().millisecondsSinceEpoch.toString(),
      callerNumber: callerNumber,
      callerName: callerName,
      timestamp: DateTime.now(),
      callType: CallType.incoming,
    );

    _transitionTo(CallState.ringing, reason: 'Incoming call');
  }

  // ---------------------------------------------------------------------------
  // Internal: State Management
  // ---------------------------------------------------------------------------

  /// Transitions to a new call state and emits the event.
  void _transitionTo(CallState newState, {String? reason}) {
    final previousState = _currentState;
    _currentState = newState;

    // Update call info if transitioning to ended.
    if (newState == CallState.ended && _currentCallInfo != null) {
      final duration = DateTime.now().difference(
        _currentCallInfo!.timestamp,
      );
      _currentCallInfo = _currentCallInfo!.copyWith(duration: duration);
    }

    // Clear call info on return to idle.
    final callInfo = _currentCallInfo;
    if (newState == CallState.ended) {
      // Keep callInfo for the ended event, but schedule clear.
      Future<void>.delayed(const Duration(seconds: 1), () {
        if (_currentState == CallState.ended) {
          _currentState = CallState.idle;
          _currentCallInfo = null;
        }
      });
    }

    if (callInfo != null) {
      final event = CallEvent(
        previousState: previousState,
        currentState: newState,
        callInfo: callInfo,
        reason: reason,
      );

      _callEventController?.add(event);
    }
  }

  /// Ensures the handler has been initialized.
  void _ensureInitialized() {
    if (!_isInitialized) {
      throw StateError(
        'CallHandler not initialized. Call initialize() first.',
      );
    }
  }
}

/// Exception thrown by [CallHandler] operations.
class CallHandlerException implements Exception {
  final String message;

  const CallHandlerException(this.message);

  @override
  String toString() => 'CallHandlerException: $message';
}
