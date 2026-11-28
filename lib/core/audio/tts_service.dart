/// Text-to-Speech service for Kevin AI Call Assistant.
///
/// Wraps the `flutter_tts` plugin to provide configurable voice output with
/// multiple voice presets representing Kevin's different speaking personas.
library;

import 'dart:async';

import 'package:flutter_tts/flutter_tts.dart';

// ---------------------------------------------------------------------------
// Voice presets
// ---------------------------------------------------------------------------

/// A named voice configuration for Kevin.
class VoicePreset {
  const VoicePreset({
    required this.name,
    required this.language,
    required this.pitch,
    required this.speechRate,
    this.volume = 1.0,
    this.voiceName,
  });

  /// Human-readable label shown in settings.
  final String name;

  /// BCP-47 language tag (e.g. `en-US`, `hi-IN`).
  final String language;

  /// Pitch multiplier.  1.0 is normal; lower = deeper.
  final double pitch;

  /// Speech rate.  0.5 is normal; higher = faster.
  final double speechRate;

  /// Volume (0.0 – 1.0).
  final double volume;

  /// Optional platform-specific voice name (e.g. `en-us-x-tpd-local`).
  /// If `null`, the platform default for [language] is used.
  final String? voiceName;
}

/// Built-in voice presets for Kevin.
abstract final class KevinVoicePresets {
  static const maleEnglish = VoicePreset(
    name: 'Kevin – English (Male)',
    language: 'en-US',
    pitch: 0.95,
    speechRate: 0.5,
  );

  static const maleHindi = VoicePreset(
    name: 'Kevin – Hindi (Male)',
    language: 'hi-IN',
    pitch: 0.95,
    speechRate: 0.45,
  );

  static const femaleEnglish = VoicePreset(
    name: 'Kevin – English (Female)',
    language: 'en-US',
    pitch: 1.15,
    speechRate: 0.5,
  );

  static const femaleHindi = VoicePreset(
    name: 'Kevin – Hindi (Female)',
    language: 'hi-IN',
    pitch: 1.15,
    speechRate: 0.45,
  );

  /// All available presets for settings UI population.
  static const List<VoicePreset> all = [
    maleEnglish,
    maleHindi,
    femaleEnglish,
    femaleHindi,
  ];
}

// ---------------------------------------------------------------------------
// TTS service
// ---------------------------------------------------------------------------

/// Callback fired when speech playback state changes.
typedef TtsStateCallback = void Function(TtsState state);

/// Possible states of the TTS engine.
enum TtsState {
  /// The engine is idle / stopped.
  idle,

  /// The engine is currently speaking.
  speaking,

  /// The engine is paused (Android only).
  paused,

  /// An error occurred.
  error,
}

/// Service that converts text to speech using the device speaker.
///
/// ```dart
/// final tts = TextToSpeechService();
/// await tts.initialize();
/// tts.setVoice(KevinVoicePresets.maleEnglish);
/// await tts.speak('Hello! This is Kevin.');
/// ```
class TextToSpeechService {
  TextToSpeechService({FlutterTts? flutterTts})
      : _tts = flutterTts ?? FlutterTts();

  // ---------------------------------------------------------------------------
  // State
  // ---------------------------------------------------------------------------

  final FlutterTts _tts;

  bool _isInitialized = false;
  TtsState _state = TtsState.idle;
  VoicePreset _currentPreset = KevinVoicePresets.maleEnglish;

  TtsStateCallback? _onStateChanged;

  final Completer<void> _speakCompleter = Completer<void>();

  // ---------------------------------------------------------------------------
  // Getters
  // ---------------------------------------------------------------------------

  /// Whether the service has been initialised.
  bool get isInitialized => _isInitialized;

  /// Current playback state.
  TtsState get state => _state;

  /// Whether the engine is currently speaking.
  bool get isSpeaking => _state == TtsState.speaking;

  /// The active voice preset.
  VoicePreset get currentPreset => _currentPreset;

  // ---------------------------------------------------------------------------
  // Lifecycle
  // ---------------------------------------------------------------------------

  /// Initialises the TTS engine and applies the current voice preset.
  Future<void> initialize() async {
    if (_isInitialized) return;

    // Register completion/state callbacks.
    _tts.setStartHandler(() => _updateState(TtsState.speaking));
    _tts.setCompletionHandler(() => _updateState(TtsState.idle));
    _tts.setCancelHandler(() => _updateState(TtsState.idle));
    _tts.setPauseHandler(() => _updateState(TtsState.paused));
    _tts.setContinueHandler(() => _updateState(TtsState.speaking));
    _tts.setErrorHandler((_) => _updateState(TtsState.error));

    await _applyPreset(_currentPreset);

    _isInitialized = true;
  }

  /// Registers a callback for speech state changes.
  void setOnStateChanged(TtsStateCallback? callback) {
    _onStateChanged = callback;
  }

  /// Releases all TTS resources.
  Future<void> dispose() async {
    await stop();
    _isInitialized = false;
    _onStateChanged = null;
  }

  // ---------------------------------------------------------------------------
  // Voice configuration
  // ---------------------------------------------------------------------------

  /// Applies a new [preset] voice configuration.
  ///
  /// If currently speaking, speech is stopped first.
  Future<void> setVoice(VoicePreset preset) async {
    if (isSpeaking) await stop();
    _currentPreset = preset;
    if (_isInitialized) {
      await _applyPreset(preset);
    }
  }

  /// Sets the speech rate (0.0 – 1.0).
  Future<void> setSpeechRate(double rate) async {
    await _tts.setSpeechRate(rate.clamp(0.0, 1.0));
  }

  /// Sets the pitch multiplier (0.5 – 2.0).
  Future<void> setPitch(double pitch) async {
    await _tts.setPitch(pitch.clamp(0.5, 2.0));
  }

  /// Sets the volume (0.0 – 1.0).
  Future<void> setVolume(double volume) async {
    await _tts.setVolume(volume.clamp(0.0, 1.0));
  }

  /// Returns the list of available TTS voices on this device.
  Future<List<Map<String, String>>> getAvailableVoices() async {
    final voices = await _tts.getVoices;
    if (voices == null) return [];
    return (voices as List)
        .map((v) => Map<String, String>.from(v as Map))
        .toList();
  }

  /// Returns the list of available TTS languages on this device.
  Future<List<String>> getAvailableLanguages() async {
    final languages = await _tts.getLanguages;
    if (languages == null) return [];
    return List<String>.from(languages);
  }

  // ---------------------------------------------------------------------------
  // Playback
  // ---------------------------------------------------------------------------

  /// Speaks the given [text].
  ///
  /// Returns a [Future] that completes when the utterance finishes.
  /// If already speaking, the current utterance is stopped first.
  Future<void> speak(String text) async {
    _ensureInitialized();
    if (text.trim().isEmpty) return;

    if (isSpeaking) await stop();

    final completer = Completer<void>();
    late TtsStateCallback listener;

    listener = (TtsState state) {
      if (state == TtsState.idle || state == TtsState.error) {
        if (!completer.isCompleted) completer.complete();
      }
    };

    final previousCallback = _onStateChanged;
    _onStateChanged = (state) {
      previousCallback?.call(state);
      listener(state);
    };

    await _tts.speak(text);

    // Wait for completion.
    await completer.future;

    // Restore previous callback.
    _onStateChanged = previousCallback;
  }

  /// Speaks [text] without awaiting completion (fire-and-forget).
  Future<void> speakAsync(String text) async {
    _ensureInitialized();
    if (text.trim().isEmpty) return;
    if (isSpeaking) await stop();
    await _tts.speak(text);
  }

  /// Stops the current utterance.
  Future<void> stop() async {
    await _tts.stop();
    _updateState(TtsState.idle);
  }

  /// Pauses the current utterance (Android only).
  Future<void> pause() async {
    await _tts.pause();
  }

  // ---------------------------------------------------------------------------
  // Internal helpers
  // ---------------------------------------------------------------------------

  void _ensureInitialized() {
    if (!_isInitialized) {
      throw StateError(
        'TextToSpeechService not initialized. Call initialize() first.',
      );
    }
  }

  Future<void> _applyPreset(VoicePreset preset) async {
    await _tts.setLanguage(preset.language);
    await _tts.setPitch(preset.pitch);
    await _tts.setSpeechRate(preset.speechRate);
    await _tts.setVolume(preset.volume);

    if (preset.voiceName != null) {
      await _tts.setVoice({'name': preset.voiceName!, 'locale': preset.language});
    }
  }

  void _updateState(TtsState newState) {
    _state = newState;
    _onStateChanged?.call(newState);
  }
}
