/// Kevin's AI brain — the central intelligence that processes caller messages
/// and generates contextual responses using Google's Gemini model.
library;

import 'package:google_generative_ai/google_generative_ai.dart';

import 'context_manager.dart';
import 'prompt_templates.dart';

/// Configuration for the [KevinBrain] instance.
class KevinBrainConfig {
  const KevinBrainConfig({
    required this.apiKey,
    this.userName = 'User',
    this.personality = KevinPersonality.casual,
    this.language = KevinLanguage.english,
    this.modelName = 'gemini-2.0-flash',
    this.maxContextMessages = 20,
    this.temperature = 0.7,
    this.maxOutputTokens = 256,
  });

  /// Gemini API key.
  final String apiKey;

  /// The name of the device owner Kevin represents.
  final String userName;

  /// Kevin's conversational personality.
  final KevinPersonality personality;

  /// Primary response language.
  final KevinLanguage language;

  /// Gemini model identifier.
  final String modelName;

  /// Maximum messages kept in context window.
  final int maxContextMessages;

  /// Sampling temperature (0.0–1.0).
  final double temperature;

  /// Max tokens per response.
  final int maxOutputTokens;

  /// Returns a copy with optional overrides.
  KevinBrainConfig copyWith({
    String? apiKey,
    String? userName,
    KevinPersonality? personality,
    KevinLanguage? language,
    String? modelName,
    int? maxContextMessages,
    double? temperature,
    int? maxOutputTokens,
  }) {
    return KevinBrainConfig(
      apiKey: apiKey ?? this.apiKey,
      userName: userName ?? this.userName,
      personality: personality ?? this.personality,
      language: language ?? this.language,
      modelName: modelName ?? this.modelName,
      maxContextMessages: maxContextMessages ?? this.maxContextMessages,
      temperature: temperature ?? this.temperature,
      maxOutputTokens: maxOutputTokens ?? this.maxOutputTokens,
    );
  }
}

/// Kevin's AI brain — processes caller messages and generates responses.
///
/// Usage:
/// ```dart
/// final brain = KevinBrain(config: KevinBrainConfig(apiKey: 'xxx'));
/// await brain.initialize();
/// final reply = await brain.processMessage('Hi, is John available?');
/// ```
class KevinBrain {
  KevinBrain({required KevinBrainConfig config})
      : _config = config,
        _contextManager =
            ConversationContextManager(maxMessages: config.maxContextMessages);

  // ---------------------------------------------------------------------------
  // State
  // ---------------------------------------------------------------------------

  KevinBrainConfig _config;
  final ConversationContextManager _contextManager;

  late GenerativeModel _model;
  late ChatSession _chat;
  bool _initialized = false;

  // ---------------------------------------------------------------------------
  // Getters
  // ---------------------------------------------------------------------------

  /// Current configuration (read-only).
  KevinBrainConfig get config => _config;

  /// Whether [initialize] has been called successfully.
  bool get isInitialized => _initialized;

  /// The underlying context manager (useful for transcript/export).
  ConversationContextManager get contextManager => _contextManager;

  // ---------------------------------------------------------------------------
  // Lifecycle
  // ---------------------------------------------------------------------------

  /// Initialises the Gemini model and starts a fresh chat session.
  ///
  /// Must be called before [processMessage] or [generateGreeting].
  Future<void> initialize() async {
    final systemPrompt = PromptTemplates.systemPrompt(
      personality: _config.personality,
      language: _config.language,
      userName: _config.userName,
    );

    _model = GenerativeModel(
      model: _config.modelName,
      apiKey: _config.apiKey,
      generationConfig: GenerationConfig(
        temperature: _config.temperature,
        maxOutputTokens: _config.maxOutputTokens,
      ),
      systemInstruction: Content.system(systemPrompt),
    );

    _chat = _model.startChat();

    // Seed the context manager with the system prompt.
    _contextManager.addSystemMessage(systemPrompt);

    _initialized = true;
  }

  /// Reconfigures Kevin (e.g. personality change mid-call) and re-initialises
  /// the model.  Existing conversation context is preserved.
  Future<void> reconfigure(KevinBrainConfig newConfig) async {
    _config = newConfig;

    final systemPrompt = PromptTemplates.systemPrompt(
      personality: _config.personality,
      language: _config.language,
      userName: _config.userName,
    );

    _model = GenerativeModel(
      model: _config.modelName,
      apiKey: _config.apiKey,
      generationConfig: GenerationConfig(
        temperature: _config.temperature,
        maxOutputTokens: _config.maxOutputTokens,
      ),
      systemInstruction: Content.system(systemPrompt),
    );

    // Rebuild chat history from context.
    final history = _contextManager
        .getContext()
        .where((m) => m.role != MessageRole.system)
        .map((m) => Content(
              m.role == MessageRole.kevin ? 'model' : 'user',
              [TextPart(m.content)],
            ))
        .toList();

    _chat = _model.startChat(history: history);
  }

  /// Resets Kevin for a new call — clears context and starts a fresh chat.
  Future<void> resetForNewCall() async {
    _contextManager.clear();
    if (_initialized) {
      await initialize();
    }
  }

  // ---------------------------------------------------------------------------
  // Core conversation
  // ---------------------------------------------------------------------------

  /// Generates Kevin's initial greeting for a new call.
  ///
  /// Returns the greeting text.
  Future<String> generateGreeting() async {
    _ensureInitialized();

    final prompt = PromptTemplates.resolve(
      PromptTemplates.greetingPrompt[_config.language]!,
      userName: _config.userName,
    );

    final response = await _chat.sendMessage(Content.text(prompt));
    final greeting = _extractText(response);

    _contextManager.addKevinMessage(greeting);
    return greeting;
  }

  /// Processes an incoming [callerMessage] and returns Kevin's response.
  ///
  /// The message and response are automatically added to the conversation
  /// context.
  Future<String> processMessage(String callerMessage) async {
    _ensureInitialized();

    // Record the caller's message.
    _contextManager.addCallerMessage(callerMessage);

    // Build the prompt using the conversation template.
    final prompt = PromptTemplates.resolveConversation(
      language: _config.language,
      userName: _config.userName,
      callerMessage: callerMessage,
    );

    try {
      final response = await _chat.sendMessage(Content.text(prompt));
      final reply = _extractText(response);

      _contextManager.addKevinMessage(reply);
      return reply;
    } on GenerativeAIException catch (e) {
      final fallback = _fallbackResponse(e);
      _contextManager.addKevinMessage(fallback);
      return fallback;
    }
  }

  // ---------------------------------------------------------------------------
  // Summary
  // ---------------------------------------------------------------------------

  /// Generates a concise summary of the conversation so far (or of the
  /// supplied [conversation] list).
  ///
  /// Uses a **separate** single-shot model call so the summary prompt doesn't
  /// pollute the ongoing chat session.
  Future<String> generateCallSummary([List<Message>? conversation]) async {
    _ensureInitialized();

    final messages = conversation ?? _contextManager.allMessages;
    if (messages.isEmpty) return 'No conversation to summarise.';

    // Build a transcript string.
    final transcript = messages
        .where((m) => m.role != MessageRole.system)
        .map((m) {
          final role = m.role == MessageRole.kevin ? 'Kevin' : 'Caller';
          return '$role: ${m.content}';
        })
        .join('\n');

    final summaryPrompt = PromptTemplates.resolveSummary(
      language: _config.language,
      userName: _config.userName,
      transcript: transcript,
    );

    // Use a one-shot model call (not the chat session).
    final summaryModel = GenerativeModel(
      model: _config.modelName,
      apiKey: _config.apiKey,
      generationConfig: GenerationConfig(
        temperature: 0.3, // Lower temp for factual summaries.
        maxOutputTokens: 512,
      ),
    );

    try {
      final response =
          await summaryModel.generateContent([Content.text(summaryPrompt)]);
      return _extractText(response);
    } on GenerativeAIException {
      return _buildLocalSummary(messages);
    }
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  void _ensureInitialized() {
    if (!_initialized) {
      throw StateError(
          'KevinBrain has not been initialized. Call initialize() first.');
    }
  }

  String _extractText(GenerateContentResponse response) {
    return response.text?.trim() ?? '...';
  }

  /// Provides a graceful fallback when the API call fails.
  String _fallbackResponse(GenerativeAIException error) {
    // Log internally if needed; return a caller-friendly message.
    return switch (_config.language) {
      KevinLanguage.english =>
        "I'm sorry, I'm having a little trouble right now. "
            "Could you repeat that, or would you like to leave a message?",
      KevinLanguage.hindi =>
        'क्षमा करें, मुझे अभी थोड़ी समस्या हो रही है। '
            'क्या आप दोहरा सकते हैं, या एक संदेश छोड़ना चाहेंगे?',
      KevinLanguage.hinglish =>
        'Sorry, mujhe abhi thodi problem ho rahi hai. '
            'Kya aap dobara bol sakte hain, ya message chhod dein?',
    };
  }

  /// Builds a minimal local summary when the API is unavailable.
  String _buildLocalSummary(List<Message> messages) {
    final callerMessages =
        messages.where((m) => m.role == MessageRole.caller).toList();
    final totalExchanges = messages
        .where((m) => m.role != MessageRole.system)
        .length;

    final buffer = StringBuffer()
      ..writeln('Call Summary (auto-generated):')
      ..writeln('- Total exchanges: $totalExchanges')
      ..writeln('- Caller messages: ${callerMessages.length}');

    if (callerMessages.isNotEmpty) {
      buffer.writeln(
          '- First caller message: "${callerMessages.first.content}"');
    }

    return buffer.toString().trimRight();
  }
}
