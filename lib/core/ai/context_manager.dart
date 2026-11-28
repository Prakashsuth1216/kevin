/// Conversation context manager for Kevin AI Call Assistant.
///
/// Tracks messages exchanged during a single call and manages the context
/// window fed to the AI model so it stays within token/message limits.
library;

import 'package:equatable/equatable.dart';

// ---------------------------------------------------------------------------
// Message model
// ---------------------------------------------------------------------------

/// The role of a participant in the conversation.
enum MessageRole {
  /// The human caller on the other end of the line.
  caller,

  /// Kevin, the AI assistant.
  kevin,

  /// System-level instruction (not shown in transcript).
  system,
}

/// A single message in the conversation.
class Message extends Equatable {
  const Message({
    required this.role,
    required this.content,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? null;

  /// Who sent this message.
  final MessageRole role;

  /// The textual content.
  final String content;

  /// When this message was recorded.  Defaults to `null` (set at creation
  /// time by the context manager if not provided).
  final DateTime? timestamp;

  /// Create a copy with optional overrides.
  Message copyWith({
    MessageRole? role,
    String? content,
    DateTime? timestamp,
  }) {
    return Message(
      role: role ?? this.role,
      content: content ?? this.content,
      timestamp: timestamp ?? this.timestamp,
    );
  }

  @override
  List<Object?> get props => [role, content, timestamp];

  @override
  String toString() => 'Message(${role.name}: ${content.length > 60 ? '${content.substring(0, 57)}...' : content})';
}

// ---------------------------------------------------------------------------
// Context manager
// ---------------------------------------------------------------------------

/// Manages the rolling conversation context for a single call session.
///
/// The context window is capped at [maxMessages] to keep the AI model's input
/// within acceptable token limits.  Older messages beyond the window are
/// evicted on a FIFO basis but are still available via [allMessages] and
/// [toTranscript].
class ConversationContextManager {
  /// Creates a new context manager.
  ///
  /// [maxMessages] controls how many messages are kept in the active context
  /// window sent to the model.  Defaults to 20.
  ConversationContextManager({this.maxMessages = 20})
      : assert(maxMessages > 0, 'maxMessages must be positive');

  /// Maximum number of messages retained in the context window.
  final int maxMessages;

  /// All messages recorded during this call (including evicted ones).
  final List<Message> _allMessages = [];

  // ---------------------------------------------------------------------------
  // Public API
  // ---------------------------------------------------------------------------

  /// Whether any messages have been recorded.
  bool get isEmpty => _allMessages.isEmpty;

  /// Whether at least one message has been recorded.
  bool get isNotEmpty => _allMessages.isNotEmpty;

  /// Total number of messages recorded (including evicted ones).
  int get length => _allMessages.length;

  /// Every message recorded during this session, oldest first.
  List<Message> get allMessages => List.unmodifiable(_allMessages);

  /// Adds a [message] to the conversation.
  ///
  /// If [message.timestamp] is `null` it is replaced with [DateTime.now].
  void addMessage(Message message) {
    final stamped = message.timestamp == null
        ? message.copyWith(timestamp: DateTime.now())
        : message;
    _allMessages.add(stamped);
  }

  /// Convenience — add a caller message.
  void addCallerMessage(String content) =>
      addMessage(Message(role: MessageRole.caller, content: content));

  /// Convenience — add a Kevin (assistant) message.
  void addKevinMessage(String content) =>
      addMessage(Message(role: MessageRole.kevin, content: content));

  /// Convenience — add a system instruction.
  void addSystemMessage(String content) =>
      addMessage(Message(role: MessageRole.system, content: content));

  /// Returns the most recent messages within the context window.
  ///
  /// System messages are always included regardless of the window size so the
  /// model never loses its instructions.
  List<Message> getContext() {
    if (_allMessages.length <= maxMessages) {
      return List.unmodifiable(_allMessages);
    }

    // Always keep system messages + the latest N non-system messages.
    final systemMessages =
        _allMessages.where((m) => m.role == MessageRole.system).toList();
    final nonSystem =
        _allMessages.where((m) => m.role != MessageRole.system).toList();

    final windowedNonSystem = nonSystem.length <= maxMessages
        ? nonSystem
        : nonSystem.sublist(nonSystem.length - maxMessages);

    // Merge & sort by timestamp.
    final merged = [...systemMessages, ...windowedNonSystem]
      ..sort((a, b) =>
          (a.timestamp ?? DateTime(0)).compareTo(b.timestamp ?? DateTime(0)));

    return List.unmodifiable(merged);
  }

  /// Clears all recorded messages and resets the context.
  void clear() => _allMessages.clear();

  /// Generates a human-readable transcript of **all** messages.
  ///
  /// Format per line:
  /// ```
  /// [HH:mm:ss] ROLE: content
  /// ```
  String toTranscript() {
    if (_allMessages.isEmpty) return '(empty conversation)';

    final buffer = StringBuffer();
    for (final msg in _allMessages) {
      if (msg.role == MessageRole.system) continue; // skip system in transcript
      final ts = msg.timestamp;
      final timeStr = ts != null
          ? '[${_pad(ts.hour)}:${_pad(ts.minute)}:${_pad(ts.second)}]'
          : '[--:--:--]';
      final roleLabel = switch (msg.role) {
        MessageRole.caller => 'Caller',
        MessageRole.kevin => 'Kevin',
        MessageRole.system => 'System',
      };
      buffer.writeln('$timeStr $roleLabel: ${msg.content}');
    }
    return buffer.toString().trimRight();
  }

  // ---------------------------------------------------------------------------
  // Internals
  // ---------------------------------------------------------------------------

  static String _pad(int n) => n.toString().padLeft(2, '0');
}
