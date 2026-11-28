/// Wake word engine for Kevin AI Call Assistant.
///
/// Uses Porcupine (Picovoice) for always-on "Hey Kevin" hotword detection.
/// Supports background listening, configurable sensitivity, and callback
/// notification on wake word detection.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:porcupine_flutter/porcupine.dart';
import 'package:porcupine_flutter/porcupine_manager.dart';
import 'package:porcupine_flutter/porcupine_error.dart';

/// Callback fired when the wake word "Hey Kevin" is detected.
typedef WakeWordCallback = void Function();

/// Callback fired on detection errors.
typedef WakeWordErrorCallback = void Function(PorcupineException error);

/// Engine for detecting the "Hey Kevin" wake word using Porcupine.
///
/// Usage:
/// ```dart
/// final engine = WakeWordEngine(accessKey: 'YOUR_PICOVOICE_KEY');
/// await engine.initialize();
/// engine.onWakeWordDetected = () => print('Hey Kevin!');
/// await engine.start();
/// ```
class WakeWordEngine extends ChangeNotifier {
  /// Picovoice access key (required for Porcupine SDK).
  final String _accessKey;

  /// Path to the custom "Hey Kevin" Porcupine keyword file (.ppn).
  /// If null, uses a built-in keyword or the default "Hey Kevin" model.
  final String? _keywordPath;

  /// Detection sensitivity (0.0 – 1.0). Higher values make detection
  /// more sensitive but increase false positives.
  double _sensitivity;

  /// Porcupine manager instance.
  PorcupineManager? _porcupineManager;

  /// Whether the engine is currently listening for the wake word.
  bool _isListening = false;

  /// Whether the engine has been initialized.
  bool _isInitialized = false;

  /// Callback when "Hey Kevin" is detected.
  WakeWordCallback? onWakeWordDetected;

  /// Callback when a detection error occurs.
  WakeWordErrorCallback? onError;

  /// Total number of detections since engine started.
  int _detectionCount = 0;

  /// Timestamp of the last detection.
  DateTime? _lastDetectionTime;

  /// Minimum interval between detections to avoid rapid-fire triggers.
  final Duration _debounceInterval;

  WakeWordEngine({
    required String accessKey,
    String? keywordPath,
    double sensitivity = 0.6,
    Duration debounceInterval = const Duration(seconds: 2),
    this.onWakeWordDetected,
    this.onError,
  })  : _accessKey = accessKey,
        _keywordPath = keywordPath,
        _sensitivity = sensitivity,
        _debounceInterval = debounceInterval;

  // ---------------------------------------------------------------------------
  // Getters
  // ---------------------------------------------------------------------------

  /// Whether the engine is currently listening for the wake word.
  bool get isListening => _isListening;

  /// Whether the engine has been initialized.
  bool get isInitialized => _isInitialized;

  /// Current sensitivity (0.0 – 1.0).
  double get sensitivity => _sensitivity;

  /// Number of times the wake word has been detected.
  int get detectionCount => _detectionCount;

  /// When the wake word was last detected.
  DateTime? get lastDetectionTime => _lastDetectionTime;

  // ---------------------------------------------------------------------------
  // Lifecycle
  // ---------------------------------------------------------------------------

  /// Initializes the Porcupine engine.
  ///
  /// Must be called before [start]. Safe to call multiple times.
  /// Requires microphone permission to be granted beforehand.
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      if (_keywordPath != null) {
        // Use custom keyword file for "Hey Kevin".
        _porcupineManager = await PorcupineManager.fromKeywordPaths(
          _accessKey,
          [_keywordPath!],
          _onWakeWordCallback,
          sensitivities: [_sensitivity],
          errorCallback: _onErrorCallback,
        );
      } else {
        // Use a built-in keyword as fallback.
        // In production, you'd provide a custom "Hey Kevin" .ppn file
        // trained on the Picovoice Console.
        _porcupineManager = await PorcupineManager.fromBuiltInKeywords(
          _accessKey,
          [BuiltInKeyword.HEY_GOOGLE], // Placeholder; replace with custom
          _onWakeWordCallback,
          sensitivities: [_sensitivity],
          errorCallback: _onErrorCallback,
        );
      }

      _isInitialized = true;
      notifyListeners();

      debugPrint('[WakeWordEngine] Initialized successfully');
    } on PorcupineException catch (e) {
      debugPrint('[WakeWordEngine] Init failed: ${e.message}');
      onError?.call(e);
      rethrow;
    }
  }

  /// Starts listening for the wake word.
  ///
  /// The engine will continuously process audio from the microphone
  /// and invoke [onWakeWordDetected] when "Hey Kevin" is detected.
  Future<void> start() async {
    if (!_isInitialized) {
      throw StateError(
        'WakeWordEngine not initialized. Call initialize() first.',
      );
    }

    if (_isListening) {
      debugPrint('[WakeWordEngine] Already listening');
      return;
    }

    try {
      await _porcupineManager?.start();
      _isListening = true;
      notifyListeners();

      debugPrint('[WakeWordEngine] Started listening for wake word');
    } on PorcupineException catch (e) {
      debugPrint('[WakeWordEngine] Start failed: ${e.message}');
      onError?.call(e);
      rethrow;
    }
  }

  /// Stops listening for the wake word.
  ///
  /// The engine remains initialized and can be restarted with [start].
  Future<void> stop() async {
    if (!_isListening) return;

    try {
      await _porcupineManager?.stop();
      _isListening = false;
      notifyListeners();

      debugPrint('[WakeWordEngine] Stopped listening');
    } on PorcupineException catch (e) {
      debugPrint('[WakeWordEngine] Stop failed: ${e.message}');
      onError?.call(e);
    }
  }

  /// Releases all resources. The engine cannot be restarted after disposal.
  @override
  void dispose() {
    _porcupineManager?.delete();
    _porcupineManager = null;
    _isInitialized = false;
    _isListening = false;
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Configuration
  // ---------------------------------------------------------------------------

  /// Updates the detection sensitivity.
  ///
  /// Requires reinitialization to take effect. Call [stop], then
  /// [dispose] and [initialize] again, then [start].
  set sensitivity(double value) {
    if (value < 0.0 || value > 1.0) {
      throw ArgumentError.value(
        value,
        'sensitivity',
        'Must be between 0.0 and 1.0',
      );
    }
    _sensitivity = value;
    notifyListeners();
  }

  /// Resets the detection counter.
  void resetDetectionCount() {
    _detectionCount = 0;
    _lastDetectionTime = null;
    notifyListeners();
  }

  /// Reinitializes the engine with current settings.
  ///
  /// Use after changing sensitivity or keyword path.
  Future<void> reinitialize() async {
    final wasListening = _isListening;

    if (_isListening) await stop();

    _porcupineManager?.delete();
    _porcupineManager = null;
    _isInitialized = false;

    await initialize();

    if (wasListening) await start();
  }

  // ---------------------------------------------------------------------------
  // Internal Callbacks
  // ---------------------------------------------------------------------------

  /// Porcupine detection callback.
  void _onWakeWordCallback(int keywordIndex) {
    // Debounce rapid detections.
    final now = DateTime.now();
    if (_lastDetectionTime != null &&
        now.difference(_lastDetectionTime!) < _debounceInterval) {
      debugPrint('[WakeWordEngine] Detection debounced');
      return;
    }

    _detectionCount++;
    _lastDetectionTime = now;
    notifyListeners();

    debugPrint(
      '[WakeWordEngine] Wake word detected! '
      '(count: $_detectionCount, keyword index: $keywordIndex)',
    );

    onWakeWordDetected?.call();
  }

  /// Porcupine error callback.
  void _onErrorCallback(PorcupineException error) {
    debugPrint('[WakeWordEngine] Error: ${error.message}');
    onError?.call(error);
  }
}
