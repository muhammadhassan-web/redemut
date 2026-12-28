import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

typedef J = Map<String, dynamic>;

List<J> jl(dynamic x) => ((x ?? []) as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
List<String> sl(dynamic x) => ((x ?? []) as List).map((e) => '$e').toList();

const levelCodes = ['A1', 'A2', 'B1', 'B2', 'C1', 'C2'];

class Store extends ChangeNotifier {
  Store._();
  static final Store i = Store._();
  late SharedPreferences p;
  final _secure = const FlutterSecureStorage();
  final List<J> levels = [];
  String apiKey = '';

  Future<void> load() async {
    p = await SharedPreferences.getInstance();
    for (final c in levelCodes) {
      levels.add(jsonDecode(await rootBundle.loadString('assets/lessons/${c.toLowerCase()}.json')) as J);
    }
    try {
      apiKey = await _secure.read(key: 'gemini_api_key_v2') ?? '';
    } catch (_) {}
  }

  Future<void> saveKey(String k) async {
    apiKey = k;
    if (k.isEmpty) {
      await _secure.delete(key: 'gemini_api_key_v2');
    } else {
      await _secure.write(key: 'gemini_api_key_v2', value: k);
    }
    notifyListeners();
  }

  void set(String k, Object v) {
    if (v is String) p.setString(k, v);
    if (v is int) p.setInt(k, v);
    if (v is double) p.setDouble(k, v);
    if (v is bool) p.setBool(k, v);
    if (v is List<String>) p.setStringList(k, v);
    notifyListeners();
  }

  String get myLevel => p.getString('my_level') ?? 'A1';
  String get tutorName => p.getString('tutor_name') ?? 'Lena';
  String get userName => p.getString('user_name') ?? '';
  String get accent => p.getString('tutor_accent') ?? 'Clear Hochdeutsch (exam)';
  String get speed => p.getString('tutor_speed') ?? 'Auto (by level)';
  String get voice => p.getString('tts_voice') ?? 'Kore';
  double get speechRate => p.getDouble('speech_rate') ?? 0.45;
  int get waitMs => p.getInt('live_wait_ms') ?? 1300;
  bool get aiOn => p.getBool('ai_on') ?? true;
  bool get earphones => p.getBool('earphones') ?? false;
  bool get english => p.getBool('show_english') ?? true;
  bool get hasAi => aiOn && apiKey.isNotEmpty;

  List<String> get done => p.getStringList('done_lessons') ?? [];
  void markDone(String id) {
    if (!done.contains(id)) set('done_lessons', [...done, id]);
  }

  int? examScore(String id) => p.getInt('exam_$id');
  void saveExam(String id, int s) {
    if (s > (examScore(id) ?? -1)) set('exam_$id', s);
  }

  J level(String code) => levels.firstWhere((l) => l['code'] == code, orElse: () => levels.first);
  int doneIn(J level) => jl(level['lessons']).where((l) => done.contains(l['id'])).length;

  Future<void> wipe() async {
    await p.clear();
    await saveKey('');
  }
}
