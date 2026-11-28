/// CallManager — orchestrates the entire call lifecycle for Kevin.
///
/// Coordinates between [CallHandler], KevinBrain, STT, TTS, and the
/// database layer. Handles auto-answer timeout, Kevin AI takeover,
/// transcript building, and call record persistence.
library;

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../ai/kevin_brain.dart';
import '../ai/context_manager.dart';
import '../audio/stt_service.dart';
import '../audio/tts_service.dart';
import '../audio/audio_recorder.dart';
import '../database/call_history_db.dart';
import '../database/models/call_record.dart';
import '../database/models/transcript.dart';
import 'call_handler.dart';
import 'call_state.dart';

/// Manages the full call lifecycle, including Kevin AI auto-answer.
///
/// When an incoming call arrives:
/// 1. Starts a configurable timer (default 15 seconds).
/// 2. If the user doesn't answer within the timeout, Kevin auto-answers.
/// 3. Kevin uses STT to listen to the caller, KevinBrain to generate
///    responses, and TTS to speak them.
/// 4. On call end, saves the transcript and summary to the database.
class CallManager extends ChangeNotifier {
  final CallHandler _callHandler;
  final KevinBrain _kevinBrain;
  final SpeechToTextService _sttService;
  final TextToSpeechService _ttsService;
  final AudioRecorderService _audioRecorder;
  final CallHistoryDatabase _callHistoryDb;

  /// Auto-answer delay in seconds. After this timeout with no user
  /// interaction, Kevin takes over the call.
  int autoAnswerDelaySec;

  /// Whether call recording is enabled.
  bool recordingEnabled;

  // ---------------------------------------------------------------------------
  // Internal state
  // ---------------------------------------------------------------------------

  /// Timer for auto-answer countdown.
  Timer? _autoAnswerTimer;

  /// Remaining seconds on the auto-answer countdown (for UI display).
  int _autoAnswerCountdown = 0;

  /// Timer for the countdown display updates (ticks every second).
  Timer? _countdownTimer;

  /// Timer tracking call duration.
  Timer? _durationTimer;

  /// Current call duration.
  Duration _callDuration = Duration.zero;

  /// Whether Kevin is currently handling the call.
  bool _isKevinHandling = false;

  /// Whether Kevin is currently speaking.
  bool _isKevinSpeaking = false;

  /// Whether Kevin is currently listening (STT active).
  bool _isListening = false;

  /// Transcript for the current call.
  TranscriptList _transcript = TranscriptList();

  /// Context manager for AI conversation.
  ConversationContextManager? _contextManager;

  /// Current call info.
  CallInfo? _currentCallInfo;

  /// Subscription to call handler events.
  StreamSubscription<CallEvent>? _callEventSubscription;

  /// Stream controller for external listeners.
  final StreamController<CallManagerEvent> _eventController =
      StreamController<CallManagerEvent>.broadcast();

  static const _uuid = Uuid();

  CallManager({
    required CallHandler callHandler,
    required KevinBrain kevinBrain,
    required SpeechToTextService sttService,
    required TextToSpeechService ttsService,
    required AudioRecorderService audioRecorder,
    required CallHistoryDatabase callHistoryDb,
    this.autoAnswerDelaySec = 15,
    this.recordingEnabled = true,
  })  : _callHandler = callHandler,
        _kevinBrain = kevinBrain,
        _sttService = sttService,
        _ttsService = ttsService,
        _audioRecorder = audioRecorder,
        _callHistoryDb = callHistoryDb;

  // ---------------------------------------------------------------------------
  // Getters
  // ---------------------------------------------------------------------------

  /// Whether Kevin AI is currently handling the call.
  bool get isKevinHandling => _isKevinHandling;

  /// Whether Kevin is currently speaking.
  bool get isKevinSpeaking => _isKevinSpeaking;

  /// Whether Kevin is currently listening to the caller.
  bool get isListening => _isListening;

  /// Current call state from the handler.
  CallState get callState => _callHandler.currentState;

  /// Current call info.
  CallInfo? get currentCallInfo => _currentCallInfo;

  /// Current call duration.
  Duration get callDuration => _callDuration;

  /// Remaining auto-answer countdown seconds (0 if not counting).
  int get autoAnswerCountdown => _autoAnswerCountdown;

  /// Whether there is an active call.
  bool get hasActiveCall => _callHandler.hasActiveCall;

  /// Current transcript.
  TranscriptList get transcript => _transcript;

  /// Stream of call manager events.
  Stream<CallManagerEvent> get onEvent => _eventController.stream;

  // ---------------------------------------------------------------------------
  // Initialization
  // ---------------------------------------------------------------------------

  /// Initializes the call manager and starts listening for call events.
  Future<void> initialize() async {
    await _callHandler.initialize();

    _callEventSubscription = _callHandler.onCallStateChanged.listen(
      _handleCallEvent,
    );
  }

  /// Cleans up resources.
  @override
  void dispose() {
    _cancelAllTimers();
    _callEventSubscription?.cancel();
    _eventController.close();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Call Lifecycle
  // ---------------------------------------------------------------------------

  /// Called when an incoming call is detected.
  ///
  /// Starts the auto-answer timer and notifies listeners.
  Future<void> onIncomingCall(CallInfo callInfo) async {
    _currentCallInfo = callInfo;
    _transcript = TranscriptList();
    _callDuration = Duration.zero;
    _isKevinHandling = false;
    _contextManager = ConversationContextManager();

    _transcript.addSystemMessage(
      'Incoming call from ${callInfo.displayCaller}',
    );

    // Start auto-answer countdown.
    _startAutoAnswerTimer();

    _emitEvent(CallManagerEventType.incomingCall, 'Incoming call');
    notifyListeners();
  }

  /// Auto-answers the call with Kevin AI after timeout.
  ///
  /// Can also be triggered manually by the user.
  Future<void> autoAnswer() async {
    _cancelAutoAnswerTimer();

    try {
      // Activate Kevin mode on the call handler.
      await _callHandler.activateKevin();

      _isKevinHandling = true;
      _currentCallInfo = _currentCallInfo?.copyWith(handledByKevin: true);

      _transcript.addSystemMessage('Kevin AI activated');
      _emitEvent(CallManagerEventType.kevinActivated, 'Kevin is handling');

      // Start recording if enabled.
      if (recordingEnabled) {
        await _audioRecorder.startRecording();
      }

      // Start the duration timer.
      _startDurationTimer();

      // Greet the caller.
      await _greetCaller();

      // Begin the listen-respond loop.
      await _startListening();

      notifyListeners();
    } catch (e) {
      _emitEvent(
        CallManagerEventType.error,
        'Failed to auto-answer: $e',
      );
    }
  }

  /// User answers the call directly (cancels auto-answer).
  Future<void> userAnswer() async {
    _cancelAutoAnswerTimer();

    try {
      await _callHandler.answerCall();
      _startDurationTimer();

      _transcript.addSystemMessage('User answered the call');
      _emitEvent(CallManagerEventType.userAnswered, 'User answered');
      notifyListeners();
    } catch (e) {
      _emitEvent(
        CallManagerEventType.error,
        'Failed to answer: $e',
      );
    }
  }

  /// Hands off the active call to Kevin mid-conversation.
  Future<void> handoffToKevin() async {
    if (_callHandler.currentState != CallState.active) return;

    try {
      await _callHandler.activateKevin();
      _isKevinHandling = true;
      _currentCallInfo = _currentCallInfo?.copyWith(handledByKevin: true);

      _transcript.addSystemMessage('Call handed off to Kevin');
      _emitEvent(CallManagerEventType.kevinActivated, 'Kevin took over');

      // Start recording if enabled and not already recording.
      if (recordingEnabled) {
        await _audioRecorder.startRecording();
      }

      await _greetCaller();
      await _startListening();

      notifyListeners();
    } catch (e) {
      _emitEvent(
        CallManagerEventType.error,
        'Handoff failed: $e',
      );
    }
  }

  /// Ends the current call, saves transcript and summary.
  Future<void> endCall() async {
    _cancelAllTimers();

    // Stop STT and TTS.
    if (_isListening) {
      await _sttService.stopListening();
      _isListening = false;
    }
    await _ttsService.stop();
    _isKevinSpeaking = false;

    // Stop recording.
    String? recordingPath;
    if (recordingEnabled) {
      recordingPath = await _audioRecorder.stopRecording();
    }

    // End the call on the platform.
    try {
      await _callHandler.endCall();
    } catch (_) {
      // Call may have already ended.
    }

    _transcript.addSystemMessage('Call ended');

    // Generate summary and save to database.
    await _saveCallRecord(recordingPath);

    _emitEvent(CallManagerEventType.callEnded, 'Call ended');

    // Reset state.
    _isKevinHandling = false;
    _contextManager?.clear();
    notifyListeners();
  }

  /// Rejects the incoming call.
  Future<void> rejectCall() async {
    _cancelAllTimers();

    try {
      await _callHandler.rejectCall();
      _transcript.addSystemMessage('Call rejected');
      _emitEvent(CallManagerEventType.callRejected, 'Call rejected');

      // Save a minimal call record for the missed/rejected call.
      await _saveCallRecord(null, callType: RecordedCallType.missed);

      notifyListeners();
    } catch (e) {
      _emitEvent(CallManagerEventType.error, 'Failed to reject: $e');
    }
  }

  // ---------------------------------------------------------------------------
  // Kevin AI Conversation Loop
  // ---------------------------------------------------------------------------

  /// Sends the initial greeting to the caller.
  Future<void> _greetCaller() async {
    final callerName = _currentCallInfo?.callerName;
    final greeting = await _kevinBrain.processMessage(
      callerName != null
          ? 'A call just came in from $callerName. Greet them.'
          : 'A call just came in from an unknown number. Greet them.',
    );

    _transcript.addKevinMessage(greeting);
    _contextManager?.addMessage(speaker: 'kevin', message: greeting);

    _isKevinSpeaking = true;
    notifyListeners();

    await _ttsService.speak(greeting);
    _isKevinSpeaking = false;
    notifyListeners();
  }

  /// Starts the STT listen-respond loop.
  Future<void> _startListening() async {
    if (!_isKevinHandling) return;
    if (_callHandler.currentState != CallState.kevinActive) return;

    _isListening = true;
    notifyListeners();

    await _sttService.startListening(
      onResult: _onCallerSpeech,
    );
  }

  /// Handles speech-to-text results from the caller.
  Future<void> _onCallerSpeech(String text, {bool isFinal = true}) async {
    if (!isFinal || text.trim().isEmpty) return;
    if (!_isKevinHandling) return;

    // Stop listening while processing.
    _isListening = false;
    await _sttService.stopListening();
    notifyListeners();

    // Record caller's message.
    _transcript.addCallerMessage(text);
    _contextManager?.addMessage(speaker: 'caller', message: text);

    // Generate Kevin's response.
    try {
      final response = await _kevinBrain.processMessage(text);

      _transcript.addKevinMessage(response);
      _contextManager?.addMessage(speaker: 'kevin', message: response);

      // Speak the response.
      _isKevinSpeaking = true;
      notifyListeners();

      await _ttsService.speak(response);

      _isKevinSpeaking = false;
      notifyListeners();

      // Resume listening.
      if (_isKevinHandling &&
          _callHandler.currentState == CallState.kevinActive) {
        await _startListening();
      }
    } catch (e) {
      _emitEvent(
        CallManagerEventType.error,
        'AI processing error: $e',
      );
      // Try to resume listening even on error.
      if (_isKevinHandling) {
        await _startListening();
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Persistence
  // ---------------------------------------------------------------------------

  /// Saves the call record to the database.
  Future<void> _saveCallRecord(
    String? recordingPath, {
    RecordedCallType? callType,
  }) async {
    if (_currentCallInfo == null) return;

    String? summary;
    if (_transcript.isNotEmpty && _isKevinHandling) {
      try {
        final messages = _contextManager?.toTranscript() ?? [];
        summary = await _kevinBrain.generateCallSummary(messages);
      } catch (e) {
        debugPrint('Failed to generate summary: $e');
      }
    }

    final record = CallRecord(
      id: _uuid.v4(),
      callerNumber: _currentCallInfo!.callerNumber,
      callerName: _currentCallInfo!.callerName,
      timestamp: _currentCallInfo!.timestamp,
      durationSeconds: _callDuration.inSeconds,
      transcriptJson:
          _transcript.isNotEmpty ? jsonEncode(_transcript.toJson()) : null,
      summary: summary,
      recordingPath: recordingPath,
      wasHandledByKevin: _isKevinHandling,
      callType:
          callType ?? (_isKevinHandling
              ? RecordedCallType.incoming
              : RecordedCallType.incoming),
    );

    try {
      await _callHistoryDb.saveCallRecord(record);
      _emitEvent(CallManagerEventType.callSaved, 'Call record saved');
    } catch (e) {
      _emitEvent(
        CallManagerEventType.error,
        'Failed to save call record: $e',
      );
    }
  }

  // ---------------------------------------------------------------------------
  // Timer Management
  // ---------------------------------------------------------------------------

  /// Starts the auto-answer countdown timer.
  void _startAutoAnswerTimer() {
    _autoAnswerCountdown = autoAnswerDelaySec;
    notifyListeners();

    // Countdown display timer — ticks every second.
    _countdownTimer = Timer.periodic(
      const Duration(seconds: 1),
      (timer) {
        _autoAnswerCountdown--;
        notifyListeners();
        if (_autoAnswerCountdown <= 0) {
          timer.cancel();
        }
      },
    );

    // Auto-answer timer — fires once after the full delay.
    _autoAnswerTimer = Timer(
      Duration(seconds: autoAnswerDelaySec),
      () {
        if (_callHandler.currentState == CallState.ringing) {
          autoAnswer();
        }
      },
    );
  }

  /// Cancels the auto-answer timer.
  void _cancelAutoAnswerTimer() {
    _autoAnswerTimer?.cancel();
    _autoAnswerTimer = null;
    _countdownTimer?.cancel();
    _countdownTimer = null;
    _autoAnswerCountdown = 0;
    notifyListeners();
  }

  /// Starts the call duration tracker.
  void _startDurationTimer() {
    _callDuration = Duration.zero;
    _durationTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) {
        _callDuration += const Duration(seconds: 1);
        notifyListeners();
      },
    );
  }

  /// Cancels all timers.
  void _cancelAllTimers() {
    _cancelAutoAnswerTimer();
    _durationTimer?.cancel();
    _durationTimer = null;
  }

  // ---------------------------------------------------------------------------
  // Event Handling
  // ---------------------------------------------------------------------------

  /// Handles call state events from the [CallHandler].
  void _handleCallEvent(CallEvent event) {
    switch (event.currentState) {
      case CallState.ringing:
        if (_currentCallInfo == null) {
          onIncomingCall(event.callInfo);
        }
        break;

      case CallState.ended:
        if (hasActiveCall || _isKevinHandling) {
          endCall();
        }
        break;

      case CallState.active:
      case CallState.kevinActive:
      case CallState.held:
      case CallState.idle:
        // Handled internally.
        break;
    }

    notifyListeners();
  }

  /// Emits a [CallManagerEvent] to external listeners.
  void _emitEvent(CallManagerEventType type, String message) {
    if (!_eventController.isClosed) {
      _eventController.add(CallManagerEvent(
        type: type,
        message: message,
        callInfo: _currentCallInfo,
        timestamp: DateTime.now(),
      ));
    }
  }
}

// =============================================================================
// Supporting Types
// =============================================================================

/// Types of events emitted by [CallManager].
enum CallManagerEventType {
  incomingCall,
  kevinActivated,
  userAnswered,
  callEnded,
  callRejected,
  callSaved,
  error,
}

/// An event emitted by [CallManager] during the call lifecycle.
class CallManagerEvent {
  final CallManagerEventType type;
  final String message;
  final CallInfo? callInfo;
  final DateTime timestamp;

  const CallManagerEvent({
    required this.type,
    required this.message,
    this.callInfo,
    required this.timestamp,
  });

  @override
  String toString() =>
      'CallManagerEvent($type: $message)';
}
