# RedeMut

**Learn German from A1 to C2 and practise speaking with a live AI voice tutor.**

![Flutter](https://img.shields.io/badge/Flutter-Android-02569B?logo=flutter&logoColor=white)
![Gemini](https://img.shields.io/badge/AI-Google%20Gemini-8E75B2)
![License](https://img.shields.io/badge/License-All%20rights%20reserved-lightgrey)

RedeMut is an Android app for German learners who want to *speak*, not only read. It combines structured lessons, pronunciation practice, flashcards and exam-style tests with a real-time voice tutor. There is no account and no developer server: each user adds their own free Gemini API key.

## Features

- **Structured course:** 58 lessons across six levels, each with grammar, vocabulary, phrases and a quiz
- **Speaking practice:** listen at normal or slow speed, repeat, and see which words were understood
- **Live voice tutor:** real-time calls in Talk or Exam mode, with adjustable level, speed, accent and voice, plus optional English subtitles
- **Role-plays:** practise the situation from a lesson on a call
- **Exam practice:** level exams and timed simulations with listening, reading, writing and speaking, with AI feedback on writing and speaking
- **Flashcards:** rounds of 20 words, with difficult words coming back first
- **Progress tracking:** completed lessons and best exam scores, saved on the phone

## Course content

| Level | Lessons | Words | Level exam | Timed simulations |
|---|---|---|---|---|
| A1 | 16 | 320 | 1 | 2 |
| A2 | 16 | 320 | 1 | 2 |
| B1 | 8 | 96 | 1 | 1 |
| B2 | 6 | 72 | 1 | 1 |
| C1 | 6 | 72 | 1 | - |
| C2 | 6 | 72 | 1 | - |
| **Total** | **58** | **952** | **6** | **6** |

## Install

1. Download `RedeMut.apk` from the [latest release](../../releases/latest). It is built for 64-bit ARM Android phones.
2. Open it and allow installation from that source, or install with `adb install -r RedeMut.apk`.
3. Accept the Terms and Privacy Policy.

### Enable the AI features

1. Create a free key at [Google AI Studio](https://aistudio.google.com/apikey).
2. In the app, open **Settings**, paste the key and tap **Save & test key**.

The key is stored encrypted on the phone. Free-tier limits set by Google apply.

## Tech stack

| Area | Technology |
|---|---|
| App | Flutter and Dart |
| Live voice | Gemini Live API over WebSocket, 16 kHz input and 24 kHz output PCM |
| Text AI | Gemini REST API with model fallback |
| Audio | `record`, `flutter_pcm_sound` |
| Speech | `speech_to_text`, `flutter_tts` |
| Storage | `shared_preferences`, `flutter_secure_storage` |
| CI/CD | GitHub Actions builds the APK and publishes a release |

## Project structure

```
lib/
  main.dart        App entry and navigation
  store.dart       Settings, progress and lesson data
  gemini.dart      Gemini text requests
  live.dart        Live voice call
  speech.dart      Text-to-speech and speech recognition
  legal.dart       Terms, Privacy Policy and welcome screen
  ui.dart          Theme and shared widgets
  screens/         Learn, lesson, exam, practice, tutor, settings
assets/lessons/    Course content, one JSON file per level
ci/                Android manifest used by the build
```

## Build from source

Requires the Flutter SDK and Android SDK.

```bash
flutter create --org com.muhammadhassan --project-name sprachfunke --platforms android .
cp ci/AndroidManifest.xml android/app/src/main/AndroidManifest.xml
rm -rf test
flutter pub get
flutter run
```

If the build reports an Android SDK version error for `flutter_pcm_sound`, raise its `compileSdk` to 36, as `.github/workflows/build.yml` does.

To publish releases from your own copy, add a base64-encoded debug-format keystore as the repository secret `KEYSTORE_B64`.

## Privacy

No account, ads, analytics or tracking. When AI features are used, speech and text go to Google under the user's own key. The full Privacy Policy and Terms are in the app ([source](lib/legal.dart)).

## Disclaimer

RedeMut is independent and is not affiliated with or endorsed by the Goethe-Institut, telc, ÖSD, the TestDaF-Institut or any other exam provider. Exam practice is original, and scores do not predict official results. AI replies can be wrong.

## Author

**Muhammad Hassan**, full-stack developer, Islamabad. [GitHub](https://github.com/muhammadhassan-web) · muhammadhassan2326@gmail.com

## License

© 2026 Muhammad Hassan. All rights reserved. See [LICENSE](LICENSE).
