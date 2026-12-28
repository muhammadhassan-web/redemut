import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'store.dart';

final _tts = FlutterTts();
final _stt = SpeechToText();

Future<void> say(String text, {bool slow = false}) async {
  await _tts.stop();
  await _tts.setLanguage('de-DE');
  await _tts.setSpeechRate(slow ? Store.i.speechRate * 0.6 : Store.i.speechRate);
  await _tts.speak(text);
}

Future<void> hush() => _tts.stop();

void Function()? _onDone;

/// Starts German speech recognition. Returns false if it is not available.
Future<bool> listen(void Function(String) onText, void Function() onDone) async {
  await _tts.stop();
  _onDone = onDone;
  final ok = await _stt.initialize(
    onStatus: (s) {
      if (s == 'done' || s == 'notListening') _finish();
    },
    onError: (_) => _finish(),
  );
  if (!ok) return false;
  await _stt.listen(onResult: (r) => onText(r.recognizedWords), localeId: 'de_DE');
  return true;
}

void _finish() {
  final f = _onDone;
  _onDone = null;
  f?.call();
}

Future<void> stopListening() async {
  await _stt.stop();
  _finish();
}

String norm(String s) => s.toLowerCase().replaceAll(RegExp(r'[^a-zäöüß0-9 ]'), '').trim();
