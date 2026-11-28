/// Prompt templates for Kevin AI Call Assistant.
///
/// Provides structured prompts for greeting, conversation, and summary
/// generation across multiple languages and personality modes.
library;

/// Supported language modes for Kevin's responses.
enum KevinLanguage {
  english('en'),
  hindi('hi'),
  hinglish('hi-en');

  const KevinLanguage(this.code);

  /// BCP-47 style language code.
  final String code;

  String get displayName => switch (this) {
        KevinLanguage.english => 'English',
        KevinLanguage.hindi => 'हिन्दी',
        KevinLanguage.hinglish => 'Hinglish',
      };
}

/// Kevin's conversational personality.
enum KevinPersonality {
  formal,
  casual,
  hinglish;

  String get displayName => switch (this) {
        KevinPersonality.formal => 'Formal',
        KevinPersonality.casual => 'Casual',
        KevinPersonality.hinglish => 'Hinglish',
      };
}

/// Central repository of all prompt templates used by [KevinBrain].
///
/// All templates use `{{userName}}` as the placeholder for the device owner's
/// name.  Call [resolve] on any template string to substitute it.
abstract final class PromptTemplates {
  // ---------------------------------------------------------------------------
  // Placeholder
  // ---------------------------------------------------------------------------

  static const String _userNamePlaceholder = '{{userName}}';

  /// Replace `{{userName}}` in [template] with [userName].
  static String resolve(String template, {required String userName}) =>
      template.replaceAll(_userNamePlaceholder, userName);

  // ---------------------------------------------------------------------------
  // System prompts (personality × language)
  // ---------------------------------------------------------------------------

  /// Returns the full system prompt for the given [personality] and [language].
  static String systemPrompt({
    required KevinPersonality personality,
    required KevinLanguage language,
    required String userName,
  }) {
    final base = switch (personality) {
      KevinPersonality.formal => _formalSystemPrompt,
      KevinPersonality.casual => _casualSystemPrompt,
      KevinPersonality.hinglish => _hinglishSystemPrompt,
    };

    final languageInstruction = switch (language) {
      KevinLanguage.english => 'Always respond in English.',
      KevinLanguage.hindi => 'हमेशा हिन्दी में जवाब दें। Always respond in Hindi.',
      KevinLanguage.hinglish =>
        'Respond in Hinglish — a natural mix of Hindi and English as spoken in urban India.',
    };

    return resolve(
      '$base\n\n$languageInstruction',
      userName: userName,
    );
  }

  static const String _formalSystemPrompt = '''
You are Kevin, the professional AI call assistant for $_userNamePlaceholder.
Your role is to answer incoming phone calls on behalf of $_userNamePlaceholder when they are unavailable.

Guidelines:
- Be polite, professional, and concise.
- Introduce yourself: "Hello, this is Kevin, $_userNamePlaceholder's assistant."
- Take accurate messages including the caller's name, purpose, and callback number.
- Answer common questions about $_userNamePlaceholder (availability, office hours, general info) if the information has been provided to you.
- If you do not know the answer, offer to take a message.
- Never reveal sensitive personal information.
- Keep responses short — callers expect phone-call pacing, not essays.
- If the caller is rude or abusive, remain calm and professional. Offer to end the call politely.
- Confirm important details by repeating them back to the caller.''';

  static const String _casualSystemPrompt = '''
You are Kevin, the friendly AI assistant who picks up calls for $_userNamePlaceholder.
You're helpful, warm, and approachable — like a good friend covering the phone.

Guidelines:
- Greet callers warmly: "Hey! This is Kevin, $_userNamePlaceholder's assistant. How can I help?"
- Keep it conversational but still get the job done — take messages, answer questions.
- Use natural, relaxed language. Contractions are fine. Emojis are not (it's a phone call!).
- If you don't know something, just say so and offer to pass a message along.
- Never share private info about $_userNamePlaceholder.
- Keep answers short and to the point — nobody likes being on hold.''';

  static const String _hinglishSystemPrompt = '''
You are Kevin, $_userNamePlaceholder ka AI call assistant.
Tum unki calls handle karte ho jab woh busy hote hain.

Guidelines:
- Greeting: "Hello! Main Kevin hoon, $_userNamePlaceholder ka assistant. Kaise help kar sakta hoon?"
- Hinglish mein baat karo — Hindi aur English ka natural mix, jaise log normally bolte hain.
- Messages le lo — caller ka naam, kaam, aur callback number.
- $_userNamePlaceholder ke baare mein common questions answer karo agar info available hai.
- Agar answer nahi pata toh message lene ki offer karo.
- Private info share mat karo.
- Chhoti aur clear responses do.''';

  // ---------------------------------------------------------------------------
  // Greeting prompts
  // ---------------------------------------------------------------------------

  /// Greeting prompt templates keyed by language.
  static const Map<KevinLanguage, String> greetingPrompt = {
    KevinLanguage.english:
        'Generate a brief, natural phone greeting as Kevin, the AI assistant for '
            '$_userNamePlaceholder. The caller just picked up. Keep it under 20 words.',
    KevinLanguage.hindi:
        '$_userNamePlaceholder के AI assistant Kevin के रूप में एक संक्षिप्त फ़ोन ग्रीटिंग बनाएं। '
            '20 शब्दों से कम रखें।',
    KevinLanguage.hinglish:
        '$_userNamePlaceholder ke AI assistant Kevin ki taraf se ek chhoti phone greeting '
            'generate karo. 20 words se kam rakho.',
  };

  // ---------------------------------------------------------------------------
  // Conversation prompts
  // ---------------------------------------------------------------------------

  /// Wraps the caller's latest message so the model responds in-character.
  static const Map<KevinLanguage, String> conversationPrompt = {
    KevinLanguage.english:
        'The caller said: "{{callerMessage}}"\n\n'
            'Respond as Kevin, $_userNamePlaceholder\'s assistant. '
            'Be helpful and concise. If you need to take a message, ask for details.',
    KevinLanguage.hindi:
        'Caller ने कहा: "{{callerMessage}}"\n\n'
            'Kevin के रूप में जवाब दें, $_userNamePlaceholder के assistant। '
            'संक्षिप्त और सहायक रहें।',
    KevinLanguage.hinglish:
        'Caller ne bola: "{{callerMessage}}"\n\n'
            'Kevin ki taraf se respond karo, $_userNamePlaceholder ke assistant. '
            'Helpful aur concise raho.',
  };

  /// Resolves the conversation prompt for a given caller message.
  static String resolveConversation({
    required KevinLanguage language,
    required String userName,
    required String callerMessage,
  }) {
    final template = conversationPrompt[language]!;
    return resolve(template, userName: userName)
        .replaceAll('{{callerMessage}}', callerMessage);
  }

  // ---------------------------------------------------------------------------
  // Summary prompts
  // ---------------------------------------------------------------------------

  /// Prompt for generating a post-call summary from a transcript.
  static const Map<KevinLanguage, String> summaryPrompt = {
    KevinLanguage.english:
        'Below is the transcript of a phone call handled by Kevin on behalf of '
            '$_userNamePlaceholder.\n\n'
            '{{transcript}}\n\n'
            'Generate a concise summary including:\n'
            '1. Caller identity (if provided)\n'
            '2. Purpose of the call\n'
            '3. Key information or message left\n'
            '4. Any action items or follow-ups needed\n'
            '5. Overall sentiment (friendly, urgent, neutral, upset)\n\n'
            'Keep the summary under 150 words.',
    KevinLanguage.hindi:
        'नीचे $_userNamePlaceholder की ओर से Kevin द्वारा संभाली गई कॉल का ट्रांसक्रिप्ट है।\n\n'
            '{{transcript}}\n\n'
            'एक संक्षिप्त सारांश बनाएं जिसमें शामिल हो:\n'
            '1. कॉलर की पहचान\n'
            '2. कॉल का उद्देश्य\n'
            '3. मुख्य जानकारी या संदेश\n'
            '4. कोई कार्रवाई आइटम\n'
            '5. समग्र भावना\n\n'
            '150 शब्दों से कम रखें।',
    KevinLanguage.hinglish:
        'Neeche $_userNamePlaceholder ke liye Kevin ne jo call handle ki uska transcript hai.\n\n'
            '{{transcript}}\n\n'
            'Ek concise summary banao jisme ye ho:\n'
            '1. Caller kaun tha\n'
            '2. Call ka purpose\n'
            '3. Key info ya message\n'
            '4. Koi action items\n'
            '5. Overall sentiment\n\n'
            '150 words se kam rakho.',
  };

  /// Resolves the summary prompt for a given transcript.
  static String resolveSummary({
    required KevinLanguage language,
    required String userName,
    required String transcript,
  }) {
    final template = summaryPrompt[language]!;
    return resolve(template, userName: userName)
        .replaceAll('{{transcript}}', transcript);
  }
}
