import 'dart:convert';
import 'package:http/http.dart' as http;
import 'store.dart';

const _base = 'https://generativelanguage.googleapis.com/v1beta';
const _models = ['gemini-3.8-flash', 'gemini-3.5-flash-lite', 'gemini-3.1-flash-lite', 'gemini-flash-latest'];

Future<String> askGemini(String system, String user, {bool json = false}) async {
  if (Store.i.apiKey.isEmpty) throw Exception('Add your Gemini API key in Settings first.');
  String last = 'No model answered.';
  for (final m in _models) {
    final r = await http
        .post(Uri.parse('$_base/models/$m:generateContent'),
            headers: {'Content-Type': 'application/json', 'x-goog-api-key': Store.i.apiKey},
            body: jsonEncode({
              'systemInstruction': {
                'parts': [
                  {'text': system}
                ]
              },
              'contents': [
                {
                  'role': 'user',
                  'parts': [
                    {'text': user}
                  ]
                }
              ],
              if (json) 'generationConfig': {'responseMimeType': 'application/json'},
            }))
        .timeout(const Duration(seconds: 40));
    final body = jsonDecode(utf8.decode(r.bodyBytes));
    if (r.statusCode == 200) {
      final parts = body['candidates']?[0]?['content']?['parts'] as List?;
      return (parts ?? []).map((p) => p['text'] ?? '').join();
    }
    last = body['error']?['message'] ?? 'Error ${r.statusCode}';
    if (r.statusCode != 404 && r.statusCode != 429 && r.statusCode < 500) break;
  }
  throw Exception(last);
}

/// Throws if the key does not work.
Future<void> testKey(String key) async {
  final r = await http
      .get(Uri.parse('$_base/models?pageSize=1'), headers: {'x-goog-api-key': key})
      .timeout(const Duration(seconds: 20));
  if (r.statusCode != 200) {
    throw Exception(jsonDecode(r.body)['error']?['message'] ?? 'Error ${r.statusCode}');
  }
}
