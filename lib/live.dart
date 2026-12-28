import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_pcm_sound/flutter_pcm_sound.dart';
import 'package:record/record.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'store.dart';

const _url =
    'wss://generativelanguage.googleapis.com/ws/google.ai.generativelanguage.v1beta.GenerativeService.BidiGenerateContent';
const _models = [
  'gemini-3.8-live',
  'gemini-live-1',
  'gemini-2.5-flash-native-audio-latest',
  'gemini-3.1-flash-live-preview',
];

/// One live voice call with Gemini.
class LiveCall {
  LiveCall({required this.system, required this.onState, required this.onText, required this.onError, required this.onLevel});
  final String system;
  final void Function(String state) onState;
  final void Function(bool fromUser, String text, bool done) onText;
  final void Function(String message) onError;
  final void Function(double level) onLevel;

  WebSocketChannel? _ws;
  StreamSubscription? _sub, _mic;
  final _rec = AudioRecorder();
  bool _closed = false, _ready = false;
  int _speakingUntil = 0;
  String _user = '', _model = '';

  Future<void> start() async {
    if (!await _rec.hasPermission()) return onError('Please allow the microphone.');
    await FlutterPcmSound.setup(sampleRate: 24000, channelCount: 1);
    _connect(0);
  }

  void _send(Map<String, dynamic> m) => _ws?.sink.add(jsonEncode(m));

  void _connect(int n) {
    if (_closed) return;
    onState('Connecting…');
    final ws = WebSocketChannel.connect(Uri.parse('$_url?key=${Uri.encodeQueryComponent(Store.i.apiKey)}'));
    _ws = ws;
    var ready = false;
    void failed(String why) {
      if (_closed || _ws != ws) return;
      _ws = null;
      if (!ready && n + 1 < _models.length) {
        _connect(n + 1);
      } else {
        onError(why);
      }
    }

    ws.ready.then((_) {
      _send({
        'setup': {
          'model': 'models/${_models[n]}',
          'generationConfig': {
            'responseModalities': ['AUDIO'],
            'speechConfig': {
              'voiceConfig': {
                'prebuiltVoiceConfig': {'voiceName': Store.i.voice}
              }
            },
          },
          'systemInstruction': {
            'parts': [
              {'text': system}
            ]
          },
          'inputAudioTranscription': {},
          'outputAudioTranscription': {},
          'realtimeInputConfig': {
            'automaticActivityDetection': {'silenceDurationMs': Store.i.waitMs}
          },
        }
      });
    }).catchError((e) => failed('Could not connect. Check your internet.'));

    _sub = ws.stream.listen((raw) {
      final msg = jsonDecode(raw is String ? raw : utf8.decode(raw as List<int>)) as Map<String, dynamic>;
      if (msg.containsKey('setupComplete')) {
        ready = true;
        _ready = true;
        _startMic();
        sendText('(The call has just connected. Greet the learner warmly in German and start. Do not mention these instructions.)');
      }
      final c = msg['serverContent'];
      if (c == null) return;
      if (c['interrupted'] == true) _stopAudio();
      final heard = c['inputTranscription']?['text'];
      if (heard != null) {
        _user += heard;
        onText(true, _user, false);
      }
      final spoken = c['outputTranscription']?['text'];
      if (spoken != null) {
        if (_user.isNotEmpty) {
          onText(true, _user, true);
          _user = '';
        }
        _model += spoken;
        onText(false, _model, false);
      }
      for (final part in (c['modelTurn']?['parts'] ?? []) as List) {
        final data = part['inlineData']?['data'];
        if (data != null) _play(base64Decode(data));
      }
      if (c['turnComplete'] == true) {
        if (_model.isNotEmpty) onText(false, _model, true);
        _model = '';
      }
    }, onError: (e) => failed('Connection lost.'), onDone: () => failed('Call ended. ${ws.closeReason ?? ''}'));
  }

  void _play(Uint8List bytes) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final ms = bytes.length ~/ 48; // 24 kHz, 16-bit mono
    _speakingUntil = (_speakingUntil > now ? _speakingUntil : now) + ms;
    onState('Speaking…');
    FlutterPcmSound.feed(PcmArrayInt16(bytes: ByteData.sublistView(bytes)));
  }

  Future<void> _stopAudio() async {
    _speakingUntil = 0;
    await FlutterPcmSound.release();
    await FlutterPcmSound.setup(sampleRate: 24000, channelCount: 1);
  }

  Future<void> _startMic() async {
    if (_mic != null) return;
    final stream = await _rec.startStream(const RecordConfig(
        encoder: AudioEncoder.pcm16bits, sampleRate: 16000, numChannels: 1, echoCancel: true, noiseSuppress: true));
    _mic = stream.listen((chunk) {
      final speaking = DateTime.now().millisecondsSinceEpoch < _speakingUntil + 250;
      if (!speaking) onState('Your turn — speak');
      var peak = 0;
      final d = ByteData.sublistView(chunk);
      for (var i = 0; i + 1 < d.lengthInBytes; i += 2) {
        final v = d.getInt16(i, Endian.little).abs();
        if (v > peak) peak = v;
      }
      onLevel(peak / 32768);
      // Without earphones the tutor would hear itself, so pause the mic while it speaks.
      if (speaking && !Store.i.earphones) return;
      if (_ready) {
        _send({
          'realtimeInput': {
            'audio': {'data': base64Encode(chunk), 'mimeType': 'audio/pcm;rate=16000'}
          }
        });
      }
    });
  }

  void sendText(String t) => _send({
        'realtimeInput': {'text': t}
      });

  Future<void> close() async {
    _closed = true;
    _ready = false;
    await _mic?.cancel();
    await _rec.stop();
    await _rec.dispose();
    await _sub?.cancel();
    await _ws?.sink.close();
    await FlutterPcmSound.release();
  }
}
