import 'dart:convert';
import 'package:flutter/material.dart' hide Page;
import 'package:flutter/services.dart';
import '../gemini.dart';
import '../live.dart';
import '../store.dart';
import '../ui.dart';

const accents = {
  'Clear Hochdeutsch (exam)': 'ACCENT: clear standard German (Hochdeutsch) like an exam listening recording. No dialect, no slang.',
  'Everyday German': "ACCENT: everyday spoken German as heard in Germany: natural contractions (hab's, gibt's, ne?) and common colloquial words.",
  'Austrian / Swiss flavour': 'ACCENT: standard German with a light Austrian or Swiss flavour and typical regional words now and then. Explain a regional word if needed.',
};
const speeds = {
  'Auto (by level)': '',
  'Very slow': 'SPEED: speak VERY slowly (about 80 words per minute) with short pauses between word groups.',
  'Slow': 'SPEED: speak slowly and very clearly (about 100-110 words per minute).',
  'Normal': 'SPEED: speak at a calm, normal pace (about 130 words per minute).',
  'Native': 'SPEED: speak at natural native speed (about 150+ words per minute).',
};
const levelRules = {
  'A1': 'The learner is a beginner (A1). Speak SLOWLY and clearly. Use very short main clauses (max. 8 words), present tense, common words. Ask ONE simple question at a time, then wait.',
  'A2': 'The learner is at A2. Speak slowly in simple everyday German. You may use Perfekt, modal verbs, weil/dass/wenn. Max. 2 short sentences per turn, then ask one follow-up question.',
  'B1': 'The learner is at B1. Speak clear standard German at a calm pace. Use past tenses and subordinate clauses. 2-3 sentences per turn; ask for reasons and opinions.',
  'B2': 'The learner is at B2. Speak natural, fluent German with some idioms and connectors. Discuss abstract topics and ask the learner to justify opinions.',
  'C1': 'The learner is at C1. Speak like an educated native speaker, idiomatic and precise.',
  'C2': 'The learner is near-native. Speak fully naturally. Do not simplify. Push with demanding questions.',
};

String tutorPrompt(String level, bool exam, String? scenario) {
  final s = Store.i;
  return [
    exam
        ? 'You are a strict but fair examiner for a standard CEFR $level German speaking exam. Run it part by part, then give short feedback.'
        : 'You are ${s.tutorName}, a warm, patient native German teacher from Germany, on a voice call with a learner.',
    if (s.userName.isNotEmpty) "The learner's name is ${s.userName}.",
    'LEVEL: ${levelRules[level]}',
    accents[s.accent] ?? '',
    speeds[s.speed] ?? '',
    if (scenario != null) 'ROLE-PLAY for this call: $scenario. Stay in this role.',
    'RULES: Keep each turn SHORT so the learner talks more than you. After you ask a question, stop and wait. If the learner makes a notable mistake, briefly say the correct sentence, then continue. If the learner is silent or says "Ich verstehe nicht", repeat more simply. If they ask in English how to say something, give the German sentence and let them repeat it. Ignore background noise fragments. Never mention that you are an AI. Never use emojis.',
  ].where((x) => x.isNotEmpty).join('\n');
}

class Line {
  Line(this.user, this.text);
  final bool user;
  String text;
  String en = '';
  bool done = false;
}

class TutorScreen extends StatefulWidget {
  const TutorScreen({super.key, this.scenario, this.level});
  final String? scenario, level;
  @override
  State<TutorScreen> createState() => _TutorState();
}

class _TutorState extends State<TutorScreen> {
  LiveCall? call;
  String state = 'Ready';
  double meter = 0;
  bool exam = false;
  late String level = widget.level ?? Store.i.myLevel;
  final lines = <Line>[];
  final input = TextEditingController();
  final scroll = ScrollController();

  Future<void> start() async {
    if (!Store.i.hasAi) return toast(context, 'Turn on AI and add your Gemini API key in Settings.');
    final c = LiveCall(
      system: tutorPrompt(level, exam, widget.scenario),
      onState: (s) {
        if (mounted && s != state) setState(() => state = s);
      },
      onLevel: (v) {
        if (mounted) setState(() => meter = v);
      },
      onText: onText,
      onError: (m) {
        if (!mounted) return;
        toast(context, m);
        hangUp();
      },
    );
    setState(() {
      call = c;
      lines.clear();
    });
    try {
      await c.start();
    } catch (e) {
      if (mounted) toast(context, '$e');
      hangUp();
    }
  }

  void onText(bool user, String text, bool done) {
    if (!mounted) return;
    setState(() {
      final open = lines.lastIndexWhere((l) => l.user == user && !l.done);
      final line = open < 0 ? Line(user, text) : lines[open];
      if (open < 0) lines.add(line);
      line.text = text;
      line.done = done;
      if (done) translate(line);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scroll.hasClients) scroll.jumpTo(scroll.position.maxScrollExtent);
    });
  }

  Future<void> translate(Line l) async {
    if (!Store.i.english || l.en.isNotEmpty) return;
    try {
      final r = jsonDecode(await askGemini(
          'Translate each German line to natural English. The input may contain learner mistakes. Reply ONLY as JSON: {"en": ["..."]} with exactly one entry per line.',
          l.text,
          json: true));
      if (mounted) setState(() => l.en = (r['en'] as List).join(' '));
    } catch (_) {}
  }

  void hangUp() {
    call?.close();
    if (mounted) {
      setState(() {
        call = null;
        state = 'Ready';
        meter = 0;
      });
    }
  }

  void send(String t) {
    if (t.trim().isEmpty || call == null) return;
    call!.sendText(t);
    setState(() => lines.add(Line(true, t)..done = true));
  }

  @override
  void dispose() {
    call?.close();
    super.dispose();
  }

  Widget pick(String label, String value, Iterable<String> options, void Function(String) set) => Row(children: [
        SizedBox(width: 70, child: dim(label)),
        Expanded(
          child: DropdownButton<String>(
              isExpanded: true,
              isDense: true,
              value: value,
              items: [for (final o in options) DropdownMenuItem(value: o, child: Text(o))],
              onChanged: call != null ? null : (v) => setState(() => set(v!))),
        ),
      ]);

  @override
  Widget build(BuildContext context) {
    final s = Store.i;
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        child: Column(children: [
          Row(children: [
            CircleAvatar(backgroundColor: amber, child: Text(s.tutorName.characters.firstOrNull ?? 'L', style: const TextStyle(color: Colors.black))),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [bold(s.tutorName), dim(state)])),
            SizedBox(width: 70, child: LinearProgressIndicator(value: meter)),
          ]),
          if (call == null) ...[
            const SizedBox(height: 8),
            Glass(
              child: Column(children: [
                pick('Level', level, levelCodes, (v) => level = v),
                const SizedBox(height: 6),
                pick('Speed', s.speed, speeds.keys, (v) => s.set('tutor_speed', v)),
                const SizedBox(height: 6),
                pick('Accent', s.accent, accents.keys, (v) => s.set('tutor_accent', v)),
              ]),
            ),
            SegmentedButton<bool>(
                segments: const [ButtonSegment(value: false, label: Text('Talk')), ButtonSegment(value: true, label: Text('Exam'))],
                selected: {exam},
                onSelectionChanged: (v) => setState(() => exam = v.first)),
            SwitchListTile(
                dense: true,
                title: const Text('Earphones – Interrupt anytime'),
                value: s.earphones,
                onChanged: (v) => setState(() => s.set('earphones', v))),
            SwitchListTile(
                dense: true,
                title: const Text('English – Subtitles'),
                value: s.english,
                onChanged: (v) => setState(() => s.set('show_english', v))),
          ],
        ]),
      ),
      Expanded(
        child: ListView(controller: scroll, padding: const EdgeInsets.all(16), children: [
          for (final l in lines)
            Align(
              alignment: l.user ? Alignment.centerRight : Alignment.centerLeft,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 290),
                child: Glass(
                  tint: l.user ? amber.withAlpha(45) : null,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(l.text),
                    if (s.english && l.en.isNotEmpty) dim(l.en, size: 12),
                    if (!l.user)
                      InkWell(
                          onTap: () {
                            Clipboard.setData(ClipboardData(text: l.text));
                            toast(context, 'Message copied so you can report it.');
                          },
                          child: const Icon(Icons.flag_outlined, size: 14, color: Colors.white38)),
                  ]),
                ),
              ),
            ),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        child: call == null
            ? FilledButton.icon(onPressed: start, icon: const Icon(Icons.call), label: const Text('Start call'))
            : Column(children: [
                Wrap(spacing: 6, children: [
                  for (final t in ['Langsamer, bitte', 'Noch einmal', 'Ich verstehe nicht'])
                    ActionChip(label: Text(t), onPressed: () => send(t)),
                ]),
                TextField(
                  controller: input,
                  decoration: InputDecoration(
                      hintText: 'Or type here...',
                      suffixIcon: IconButton(
                          icon: const Icon(Icons.send),
                          onPressed: () {
                            send(input.text);
                            input.clear();
                          })),
                ),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(child: OutlinedButton(onPressed: () => send('Ich bin fertig.'), child: const Text("I'm done"))),
                  const SizedBox(width: 10),
                  Expanded(
                      child: FilledButton(
                          style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
                          onPressed: hangUp,
                          child: const Text('Hang up'))),
                ]),
              ]),
      ),
    ]);
  }
}
