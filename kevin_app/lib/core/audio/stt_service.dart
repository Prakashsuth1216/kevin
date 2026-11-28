/// Speech-to-Text service for Kevin AI Call Assistant.
///
/// Wraps the `speech_to_text` plugin to provide real-time transcription with
/// support for Hindi, English, and automatic language detection.
library;

import 'dart:async';

import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Supported speech recognition locales.
enum SttLanguage {
  english('en_US', 'English'),
  hindi('hi_IN', 'Hindi');

  const SttLanguage(this.localeId, this.displayName);

  /// Platform locale identifier (e.g. `en_US`).
  final String localeId;

  /// Human-readable label.
  final String displayName;
}

/// Callback fired as partial / final recognition results arrive.
typedef SttResultCallback = void Function(String text, bool isFinal);

/// Callback fired when an error occurs during recognition.
typedef SttErrorCallback = void Function(String errorMessage);

/// Callback fired when listening status changes.
typedef SttStatusCallback = void Function(bool isListening);

/// Service that converts speech to text using the device microphone.
///
/// ```dart
/// final stt = SpeechToTextService();
/// if (await stt.initialize()) {
///   await stt.startListening(
///     onResult: (text, isFinal) => print(text),
///   );
/// }
/// ```
class SpeechToTextService {
  SpeechToTextService({SpeechToText? speechToText})
      : _speech = speechToText ?? SpeechToText();

  // ---------------------------------------------------------------------------
  // State
  // ---------------------------------------------------------------------------

  final SpeechToText _speech;

  bool _isInitialized = false;
  bool _isListening = false;
  SttLanguage _currentLanguage = SttLanguage.english;

  SttResultCallback? _onResult;
  SttErrorCallback? _onError;
  SttStatusCallback? _onStatus;

  /// Silence duration before the recogniser automatically stops (ms).
  Duration _pauseFor = const Duration(seconds: 3);

  /// Maximum continuous listening duration (ms).
  Duration _listenFor = const Duration(seconds: 30);

  // ---------------------------------------------------------------------------
  // Getters
  // ---------------------------------------------------------------------------

  /// Whether the service has been successfully initialised.
  bool get isInitialized => _isInitialized;

  /// Whether the service is currently transcribing.
  bool get isListening => _isListening;

  /// The language currently configured for recognition.
  SttLanguage get currentLanguage => _currentLanguage;

  // ---------------------------------------------------------------------------
  // Configuration
  // ---------------------------------------------------------------------------

  /// Sets the recognition language.  Takes effect on the **next** call to
  /// [startListening].
  void setLanguage(SttLanguage language) => _currentLanguage = language;

  /// Sets the silence-timeout before auto-stop.
  void setPauseFor(Duration duration) => _pauseFor = duration;

  /// Sets the maximum continuous listening duration.
  void setListenFor(Duration duration) => _listenFor = duration;

  // ---------------------------------------------------------------------------
  // Lifecycle
  // ---------------------------------------------------------------------------

  /// Initialises the speech recognition engine.
  ///
  /// Returns `true` if speech recognition is available on this device.
  Future<bool> initialize() async {
    if (_isInitialized) return true;

    _isInitialized = await _speech.initialize(
      onError: _handleError,
      onStatus: _handleStatus,
      debugLogging: false,
    );

    return _isInitialized;
  }

  /// Checks whether speech recognition is available without initialising.
  Future<bool> isAvailable() async {
    if (!_isInitialized) {
      return initialize();
    }
    return _speech.isAvailable;
  }

  /// Returns the list of locales supported by the device.
  Future<List<SttLanguage>> availableLanguages() async {
    if (!_isInitialized) await initialize();

    final locales = await _speech.locales();
    final supported = <SttLanguage>[];
    for (final lang in SttLanguage.values) {
      if (locales.any((l) => l.localeId.startsWith(lang.localeId.split('_')[0]))) {
        supported.add(lang);
      }
    }
    return supported;
  }

  // ---------------------------------------------------------------------------
  // Listening
  // ---------------------------------------------------------------------------

  /// Starts listening for speech.
  ///
  /// [onResult] is called with partial and final transcription results.
  /// [onError] is called if recognition encounters an error.
  /// [onStatus] is called when the listening state changes.
  /// [language] overrides the current language for this session only.
  Future<void> startListening({
    required SttResultCallback onResult,
    SttErrorCallback? onError,
    SttStatusCallback? onStatus,
    SttLanguage? language,
  }) async {
    if (!_isInitialized) {
      final available = await initialize();
      if (!available) {
        onError?.call('Speech recognition is not available on this device.');
        return;
      }
    }

    if (_isListening) {
      await stopListening();
    }

    _onResult = onResult;
    _onError = onError;
    _onStatus = onStatus;

    final locale = (language ?? _currentLanguage).localeId;

    _isListening = true;
    _onStatus?.call(true);

    await _speech.listen(
      onResult: _handleResult,
      localeId: locale,
      listenFor: _listenFor,
      pauseFor: _pauseFor,
      partialResults: true,
      cancelOnError: false,
      listenMode: ListenMode.dictation,
    );
  }

  /// Stops an active listening session.
  Future<void> stopListening() async {
    if (!_isListening) return;
    await _speech.stop();
    _isListening = false;
    _onStatus?.call(false);
  }

  /// Cancels the current listening session without delivering a final result.
  Future<void> cancel() async {
    if (!_isListening) return;
    await _speech.cancel();
    _isListening = false;
    _onStatus?.call(false);
  }

  /// Releases all resources.  The service must be re-initialised after this.
  void dispose() {
    if (_isListening) {
      _speech.cancel();
    }
    _isListening = false;
    _isInitialized = false;
    _onResult = null;
    _onError = null;
    _onStatus = null;
  }

  // ---------------------------------------------------------------------------
  // Internal handlers
  // ---------------------------------------------------------------------------

  void _handleResult(SpeechRecognitionResult result) {
    _onResult?.call(
      result.recognizedWords,
      result.finalResult,
    );

    if (result.finalResult) {
      _isListening = false;
      _onStatus?.call(false);
    }
  }

  void _handleError(SpeechRecognitionError error) {
    _onError?.call('${error.errorMsg} (permanent: ${error.permanent})');
    if (error.permanent) {
      _isListening = false;
      _onStatus?.call(false);
    }
  }

  void _handleStatus(String status) {
    final listening = status == 'listening';
    if (_isListening != listening) {
      _isListening = listening;
      _onStatus?.call(listening);
    }
  }
}
