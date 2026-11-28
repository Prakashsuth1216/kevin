# Kevin — Your AI Call Assistant

Kevin is an AI-powered call assistant built with Flutter. It leverages Google's Gemini AI, wake-word detection (Picovoice/Porcupine), speech-to-text, and text-to-speech to provide intelligent, hands-free call management on Android.

## Features

- 🎙️ **Wake-word activation** — Say "Hey Kevin" to start interacting
- 🤖 **AI-powered responses** — Gemini generates context-aware replies during calls
- 📞 **Call management** — Screen, answer, and manage incoming/outgoing calls
- 📋 **Call history** — Browse and search past call logs with AI summaries
- 🔔 **Smart notifications** — Get notified about important calls and follow-ups
- 🌙 **Dark & Light themes** — Polished UI with Kevin brand styling

## Tech Stack

| Layer             | Technology                                      |
| ----------------- | ----------------------------------------------- |
| Framework         | Flutter 3.x (Dart)                              |
| AI                | Google Generative AI (Gemini)                    |
| Wake Word         | Picovoice / Porcupine                            |
| Speech            | flutter_tts, speech_to_text                      |
| Phone Integration | phone_state, flutter_phone_direct_caller, call_log |
| State Management  | Provider                                         |
| Routing           | GoRouter                                         |
| Local Storage     | Hive                                             |
| Notifications     | flutter_local_notifications                      |

## Getting Started

### Prerequisites

- Flutter SDK ≥ 3.13.0
- Dart SDK ≥ 3.1.0
- Android Studio / VS Code with Flutter extensions
- An Android device or emulator (API 26+)
- Picovoice Access Key ([picovoice.ai](https://picovoice.ai))
- Google Gemini API Key ([ai.google.dev](https://ai.google.dev))

### Installation

```bash
# 1. Clone the repository
https://github.com/Prakashsuth1216/kevin.git
cd kevin_app

# 2. Install dependencies
flutter pub get

# 3. Generate code (Hive adapters, JSON serialization)
flutter pub run build_runner build --delete-conflicting-outputs

# 4. Configure API keys
#    Create a file at lib/config/secrets.dart:
#
#    abstract final class Secrets {
#      static const String geminiApiKey = 'YOUR_GEMINI_API_KEY';
#      static const String picovoiceAccessKey = 'YOUR_PICOVOICE_ACCESS_KEY';
#    }
#
#    ⚠️ Do NOT commit this file — it is in .gitignore.

# 5. Run on a connected device
flutter run
```

### Android Permissions

Kevin requires the following permissions (handled via `permission_handler`):

| Permission         | Purpose                            |
| ------------------ | ---------------------------------- |
| RECORD_AUDIO       | Wake-word detection & speech-to-text |
| READ_PHONE_STATE   | Detect incoming / outgoing calls   |
| CALL_PHONE         | Direct-dial outgoing calls         |
| READ_CALL_LOG      | Access call history                |
| POST_NOTIFICATIONS | Show local notifications           |

## Project Structure

```
kevin_app/
├── lib/
│   ├── main.dart               # App entry point
│   ├── app/
│   │   ├── app.dart            # KevinApp root widget
│   │   ├── routes.dart         # GoRouter configuration
│   │   └── theme.dart          # Light & dark themes
│   ├── config/                 # API keys & environment config
│   ├── models/                 # Hive & JSON data models
│   ├── services/               # TTS, STT, Gemini, Call, Notification
│   ├── providers/              # State management (ChangeNotifiers)
│   ├── screens/                # Page-level widgets
│   └── widgets/                # Shared / reusable components
├── test/                       # Unit & widget tests
├── assets/
│   └── fonts/                  # Poppins font files
├── pubspec.yaml
├── analysis_options.yaml
└── README.md
```

## Development

```bash
# Run tests
flutter test

# Analyze code
flutter analyze

# Format code
dart format lib/ test/

# Regenerate code
flutter pub run build_runner build --delete-conflicting-outputs

# Watch mode (auto-rebuild generated files)
flutter pub run build_runner watch --delete-conflicting-outputs
```

## Configuration

Kevin stores user preferences locally using Hive. Key settings:

- **Theme mode** — System / Light / Dark
- **Wake word sensitivity** — Adjust Porcupine sensitivity
- **AI personality** — Customise Gemini's response style
- **Notification preferences** — Toggle call alerts

## License

This project is proprietary. All rights reserved.
