/// Audio recording service for Kevin AI Call Assistant.
///
/// Records call audio and saves it to local storage for later playback
/// or analysis.  Uses `record` package (platform audio recording).
library;

import 'dart:async';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

/// Possible states of the recorder.
enum RecorderState {
  /// No recording in progress.
  idle,

  /// Actively recording audio.
  recording,

  /// Recording is paused (can be resumed).
  paused,
}

/// Callback fired when the recorder state changes.
typedef RecorderStateCallback = void Function(RecorderState state);

/// Service that records call audio to local storage.
///
/// ```dart
/// final recorder = AudioRecorderService();
/// await recorder.initialize();
/// final path = await recorder.startRecording();
/// // ... later
/// final savedPath = await recorder.stopRecording();
/// ```
class AudioRecorderService {
  AudioRecorderService({AudioRecorder? recorder})
      : _recorder = recorder ?? AudioRecorder();

  // ---------------------------------------------------------------------------
  // State
  // ---------------------------------------------------------------------------

  final AudioRecorder _recorder;

  RecorderState _state = RecorderState.idle;
  String? _currentRecordingPath;
  DateTime? _recordingStartTime;

  RecorderStateCallback? _onStateChanged;

  /// Directory where recordings are stored.
  String? _recordingsDirectory;

  // ---------------------------------------------------------------------------
  // Getters
  // ---------------------------------------------------------------------------

  /// Current recorder state.
  RecorderState get state => _state;

  /// Whether a recording is in progress.
  bool get isRecording => _state == RecorderState.recording;

  /// Whether the recording is paused.
  bool get isPaused => _state == RecorderState.paused;

  /// Path of the current (or most recent) recording, if any.
  String? get currentRecordingPath => _currentRecordingPath;

  /// When the current recording started.
  DateTime? get recordingStartTime => _recordingStartTime;

  // ---------------------------------------------------------------------------
  // Lifecycle
  // ---------------------------------------------------------------------------

  /// Initialises the recorder and ensures the recordings directory exists.
  Future<void> initialize() async {
    _recordingsDirectory = await _getRecordingsDirectory();
  }

  /// Registers a callback for state changes.
  void setOnStateChanged(RecorderStateCallback? callback) {
    _onStateChanged = callback;
  }

  /// Releases resources.
  Future<void> dispose() async {
    if (isRecording || isPaused) {
      await stopRecording();
    }
    _recorder.dispose();
    _onStateChanged = null;
  }

  // ---------------------------------------------------------------------------
  // Permission
  // ---------------------------------------------------------------------------

  /// Checks whether the app has microphone permission.
  Future<bool> hasPermission() async {
    return _recorder.hasPermission();
  }

  // ---------------------------------------------------------------------------
  // Recording
  // ---------------------------------------------------------------------------

  /// Starts recording audio.
  ///
  /// Returns the file path where the recording will be saved.
  /// Throws if already recording.
  ///
  /// [fileName] is optional — if omitted, a timestamped name is generated.
  /// [encoder] defaults to AAC for broad compatibility.
  Future<String> startRecording({
    String? fileName,
    AudioEncoder encoder = AudioEncoder.aacLc,
    int bitRate = 128000,
    int samplingRate = 44100,
  }) async {
    if (isRecording || isPaused) {
      throw StateError('A recording is already in progress.');
    }

    final hasPerms = await hasPermission();
    if (!hasPerms) {
      throw StateError('Microphone permission not granted.');
    }

    await _ensureDirectoryExists();

    final name = fileName ?? _generateFileName();
    final extension = _extensionForEncoder(encoder);
    final path = '$_recordingsDirectory/$name$extension';

    _currentRecordingPath = path;
    _recordingStartTime = DateTime.now();

    await _recorder.start(
      RecordConfig(
        encoder: encoder,
        bitRate: bitRate,
        sampleRate: samplingRate,
      ),
      path: path,
    );

    _updateState(RecorderState.recording);
    return path;
  }

  /// Stops the current recording and returns the saved file path.
  ///
  /// Returns `null` if no recording was in progress.
  Future<String?> stopRecording() async {
    if (_state == RecorderState.idle) return null;

    final path = await _recorder.stop();
    _updateState(RecorderState.idle);
    return path ?? _currentRecordingPath;
  }

  /// Pauses the current recording.
  Future<void> pauseRecording() async {
    if (!isRecording) return;
    await _recorder.pause();
    _updateState(RecorderState.paused);
  }

  /// Resumes a paused recording.
  Future<void> resumeRecording() async {
    if (!isPaused) return;
    await _recorder.resume();
    _updateState(RecorderState.recording);
  }

  /// Cancels the current recording and deletes the partial file.
  Future<void> cancelRecording() async {
    if (_state == RecorderState.idle) return;

    await _recorder.stop();
    _updateState(RecorderState.idle);

    // Clean up the partial file.
    if (_currentRecordingPath != null) {
      final file = File(_currentRecordingPath!);
      if (await file.exists()) {
        await file.delete();
      }
    }
    _currentRecordingPath = null;
  }

  // ---------------------------------------------------------------------------
  // File management
  // ---------------------------------------------------------------------------

  /// Returns the file path for a recording, to be used externally.
  ///
  /// [fileName] is the base name (without directory or extension).
  String getRecordingPath(String fileName, {String extension = '.m4a'}) {
    return '$_recordingsDirectory/$fileName$extension';
  }

  /// Lists all saved recording files, newest first.
  Future<List<FileSystemEntity>> listRecordings() async {
    final dir = Directory(_recordingsDirectory!);
    if (!await dir.exists()) return [];

    final files = await dir
        .list()
        .where((entity) => entity is File)
        .toList();

    files.sort((a, b) => b.path.compareTo(a.path));
    return files;
  }

  /// Deletes a recording by its full [path].
  Future<bool> deleteRecording(String path) async {
    final file = File(path);
    if (await file.exists()) {
      await file.delete();
      return true;
    }
    return false;
  }

  /// Returns the total size of all recordings in bytes.
  Future<int> totalStorageUsed() async {
    final recordings = await listRecordings();
    var total = 0;
    for (final entity in recordings) {
      if (entity is File) {
        total += await entity.length();
      }
    }
    return total;
  }

  // ---------------------------------------------------------------------------
  // Internal helpers
  // ---------------------------------------------------------------------------

  Future<String> _getRecordingsDirectory() async {
    final appDir = await getApplicationDocumentsDirectory();
    return '${appDir.path}/kevin_recordings';
  }

  Future<void> _ensureDirectoryExists() async {
    if (_recordingsDirectory == null) {
      _recordingsDirectory = await _getRecordingsDirectory();
    }
    final dir = Directory(_recordingsDirectory!);
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
  }

  String _generateFileName() {
    final now = DateTime.now();
    return 'kevin_call_'
        '${now.year}'
        '${now.month.toString().padLeft(2, '0')}'
        '${now.day.toString().padLeft(2, '0')}_'
        '${now.hour.toString().padLeft(2, '0')}'
        '${now.minute.toString().padLeft(2, '0')}'
        '${now.second.toString().padLeft(2, '0')}';
  }

  String _extensionForEncoder(AudioEncoder encoder) {
    return switch (encoder) {
      AudioEncoder.aacLc || AudioEncoder.aacEld || AudioEncoder.aacHe => '.m4a',
      AudioEncoder.opus => '.opus',
      AudioEncoder.wav => '.wav',
      AudioEncoder.flac => '.flac',
      _ => '.m4a',
    };
  }

  void _updateState(RecorderState newState) {
    _state = newState;
    _onStateChanged?.call(newState);
  }
}
