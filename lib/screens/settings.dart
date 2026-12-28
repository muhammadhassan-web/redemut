import 'package:flutter/material.dart' hide Page;
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../gemini.dart';
import '../legal.dart';
import '../speech.dart';
import '../store.dart';
import '../ui.dart';

const voices = {
  'Kore': 'female, calm',
  'Aoede': 'female, bright',
  'Leda': 'female, young',
  'Zephyr': 'female, light',
  'Puck': 'male, upbeat',
  'Charon': 'male, deep',
  'Orus': 'male, firm',
  'Fenrir': 'male, lively',
};

void open(String url) => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsState();
}

class _SettingsState extends State<SettingsScreen> {
  final key = TextEditingController(text: Store.i.apiKey);
  bool hidden = true, busy = false;
  late double wait = Store.i.waitMs / 1000, rate = Store.i.speechRate;

  Future<void> save() async {
    final k = key.text.trim();
    if (k.isEmpty) return;
    setState(() => busy = true);
    try {
      await testKey(k);
      await Store.i.saveKey(k);
      if (mounted) toast(context, 'Key saved. It works.');
    } catch (e) {
      if (mounted) toast(context, 'Key did not work: $e');
    }
    if (mounted) setState(() => busy = false);
  }

  Widget field(String label, String k, String value) => TextFormField(
      initialValue: value,
      decoration: InputDecoration(labelText: label),
      onChanged: (v) => Store.i.p.setString(k, v.trim()));

  @override
  Widget build(BuildContext context) {
    final s = Store.i;
    return ListView(padding: const EdgeInsets.all(16), children: [
      heading('Learning'),
      Glass(
        child: Row(children: [
          const Expanded(child: Text('My level')),
          DropdownButton<String>(
              value: s.myLevel,
              items: [for (final c in levelCodes) DropdownMenuItem(value: c, child: Text(c))],
              onChanged: (v) => s.set('my_level', v!)),
        ]),
      ),
      heading('AI & voice'),
      Glass(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('AI & voice features'),
              subtitle: const Text('Sends your speech and text to Google Gemini.'),
              value: s.aiOn,
              onChanged: (v) => s.set('ai_on', v)),
          bold('Gemini API key'),
          const SizedBox(height: 6),
          dim('How to get your free key (1 minute):\n1. Tap "Get a free key" and sign in with Google.\n2. Tap "Create API key".\n3. Copy the key.\n4. Come back, tap "Paste", then "Save & test key".'),
          TextField(
              controller: key,
              obscureText: hidden,
              decoration: InputDecoration(
                  hintText: 'Paste your key',
                  suffixIcon: IconButton(
                      icon: Icon(hidden ? Icons.visibility : Icons.visibility_off),
                      onPressed: () => setState(() => hidden = !hidden)))),
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: [
            FilledButton(onPressed: busy ? null : save, child: Text(busy ? 'Testing…' : 'Save & test key')),
            OutlinedButton(
                onPressed: () async {
                  final d = await Clipboard.getData('text/plain');
                  key.text = d?.text?.trim() ?? '';
                },
                child: const Text('Paste')),
            TextButton(onPressed: () => open('https://aistudio.google.com/apikey'), child: const Text('Get a free key')),
            TextButton(
                onPressed: () {
                  key.clear();
                  s.saveKey('');
                },
                child: const Text('Remove')),
          ]),
          TextButton.icon(
              icon: const Icon(Icons.mic),
              label: const Text('Mic & voice check'),
              onPressed: () async {
                final ok = await listen((t) => toast(context, 'Heard: $t'), () {});
                if (!ok && context.mounted) toast(context, 'Microphone or speech recognition is not available.');
              }),
        ]),
      ),
      heading('Tutor'),
      Glass(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          field('Your name', 'user_name', s.userName),
          field('Tutor name', 'tutor_name', s.tutorName),
          const SizedBox(height: 12),
          dim('Live call voice'),
          DropdownButton<String>(
              isExpanded: true,
              value: s.voice,
              items: [for (final v in voices.entries) DropdownMenuItem(value: v.key, child: Text('${v.key} — ${v.value}'))],
              onChanged: (v) => s.set('tts_voice', v!)),
          dim('Thinking time before the tutor answers: ${wait.toStringAsFixed(1)} s'),
          Slider(
              min: 0.5,
              max: 3,
              divisions: 25,
              value: wait,
              onChanged: (v) => setState(() => wait = v),
              onChangeEnd: (v) => s.set('live_wait_ms', (v * 1000).round())),
          dim('Speaking speed (lessons): ${rate.toStringAsFixed(2)}'),
          Slider(
              min: 0.2,
              max: 0.8,
              divisions: 12,
              value: rate,
              onChanged: (v) => setState(() => rate = v),
              onChangeEnd: (v) => s.set('speech_rate', v)),
          TextButton.icon(
              icon: const Icon(Icons.volume_up),
              label: const Text('Test German voice'),
              onPressed: () => say('Hallo! Schön, dass du da bist.')),
        ]),
      ),
      heading('Privacy & about'),
      Glass(
        child: Column(children: [
          ListTile(title: const Text('Privacy Policy'), onTap: () => openPrivacy(context)),
          ListTile(title: const Text('Terms and Conditions'), onTap: () => openTerms(context)),
          ListTile(title: const Text('Report AI content'), onTap: () => report(context, 'Describe the problem:\n')),
          ListTile(
              title: const Text('Third-party notices'),
              onTap: () => showLicensePage(context: context, applicationName: 'RedeMut')),
          ListTile(
              title: const Text('Delete all my data'),
              textColor: Colors.redAccent,
              onTap: () async {
                final yes = await showDialog<bool>(
                    context: context,
                    builder: (c) => AlertDialog(title: const Text('Delete progress and API key?'), actions: [
                          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
                          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Delete')),
                        ]));
                if (yes == true) {
                  key.clear();
                  await s.wipe();
                }
              }),
          const SizedBox(height: 8),
          dim('RedeMut · version 1.0.0\n© 2026 Muhammad Hassan', size: 12),
        ]),
      ),
    ]);
  }
}
