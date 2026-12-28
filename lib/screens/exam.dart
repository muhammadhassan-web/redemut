import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart' hide Page;
import '../gemini.dart';
import '../speech.dart';
import '../store.dart';
import '../ui.dart';
import 'lesson.dart' show Choice;

/// Groups exam sections into modules, keeping their order.
List<(String, List<J>)> modulesOf(J exam) {
  final out = <(String, List<J>)>[];
  for (final s in jl(exam['sections'])) {
    final m = '${s['module'] ?? s['name']}';
    if (out.isNotEmpty && out.last.$1 == m) {
      out.last.$2.add(s);
    } else {
      out.add((m, [s]));
    }
  }
  return out;
}

class ExamIntro extends StatefulWidget {
  const ExamIntro({super.key, required this.exam, required this.id, required this.timed});
  final J exam;
  final String id;
  final bool timed;
  @override
  State<ExamIntro> createState() => _IntroState();
}

class _IntroState extends State<ExamIntro> {
  late bool timer = widget.timed;

  @override
  Widget build(BuildContext context) {
    final e = widget.exam;
    final mods = modulesOf(e);
    final minutes = (e['moduleMinutes'] ?? {}) as Map;
    final total = minutes.values.fold<int>(0, (a, b) => a + (b as int));
    return Page(
      title: widget.timed ? 'Exam simulation' : 'Level exam',
      child: ListView(padding: const EdgeInsets.all(16), children: [
        bold('${e['title']}', size: 19),
        const SizedBox(height: 8),
        Text('${e['note'] ?? ''}'),
        const SizedBox(height: 12),
        Glass(
          child: Column(children: [
            for (final m in mods)
              ListTile(
                  dense: true,
                  title: Text(m.$1),
                  subtitle: Text('${m.$2.fold<int>(0, (a, s) => a + jl(s['items']).length)} tasks'),
                  trailing: minutes[m.$1] == null ? null : Text('${minutes[m.$1]} min')),
            if (total > 0) ListTile(dense: true, title: bold('Total'), trailing: bold('$total min')),
          ]),
        ),
        Text('To pass you need ${e['passPercent'] ?? 60}%.'),
        if (widget.timed)
          SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Exam timer'),
              subtitle: const Text('When the time is up, the next module starts.'),
              value: timer,
              onChanged: (v) => setState(() => timer = v)),
        const SizedBox(height: 8),
        FilledButton.icon(
            icon: const Icon(Icons.play_arrow),
            label: Text('Start with ${mods.first.$1}'),
            onPressed: () => Navigator.pushReplacement(context,
                MaterialPageRoute(builder: (_) => ExamRun(exam: e, id: widget.id, timer: timer)))),
      ]),
    );
  }
}

class ExamRun extends StatefulWidget {
  const ExamRun({super.key, required this.exam, required this.id, required this.timer});
  final J exam;
  final String id;
  final bool timer;
  @override
  State<ExamRun> createState() => _RunState();
}

class _RunState extends State<ExamRun> {
  late final mods = modulesOf(widget.exam);
  final Map<String, Object> answers = {};
  final Map<String, int> plays = {};
  final List<String> notes = [];
  int m = 0, left = 0;
  Timer? clock;
  String? recording, result;
  bool grading = false;

  @override
  void initState() {
    super.initState();
    startClock();
  }

  void startClock() {
    clock?.cancel();
    final min = (widget.exam['moduleMinutes'] as Map?)?[mods[m].$1] as int?;
    if (!widget.timer || min == null) return;
    left = min * 60;
    clock = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => left--);
      if (left <= 0) next();
    });
  }

  void next() {
    hush();
    if (m < mods.length - 1) {
      setState(() => m++);
      startClock();
    } else {
      submit();
    }
  }

  Future<void> submit() async {
    clock?.cancel();
    setState(() => grading = true);
    final scores = <double>[];
    final lines = <String>[];
    for (var mi = 0; mi < mods.length; mi++) {
      var sum = 0.0, n = 0;
      for (var si = 0; si < mods[mi].$2.length; si++) {
        final items = jl(mods[mi].$2[si]['items']);
        for (var ii = 0; ii < items.length; ii++) {
          final it = items[ii], a = answers['$mi.$si.$ii'];
          if (it['kind'] == 'mc' || it['kind'] == 'listen') {
            n++;
            if (a == it['answer']) sum++;
          } else {
            final text = (a as String?)?.trim() ?? '';
            if (text.isEmpty) {
              n++;
            } else if (Store.i.hasAi) {
              try {
                final r = jsonDecode(await askGemini(
                    'You are a strict but fair examiner for a German exam. Grade by task fulfilment, coherence, vocabulary and grammar. Reply ONLY as JSON: {"score": <int 0-100>, "feedback": "<2-3 sentences in English, 1 strength and 1 concrete improvement>"}',
                    'Task: ${it['prompt']}\nAnswer: $text',
                    json: true));
                n++;
                sum += (r['score'] as num) / 100;
                notes.add('${mods[mi].$1}: ${r['score']}/100. ${r['feedback']}');
              } catch (e) {
                notes.add('${mods[mi].$1}: not graded ($e)');
              }
            } else {
              notes.add('${mods[mi].$1}: not graded. Add an API key to grade writing and speaking.');
            }
          }
        }
      }
      if (n > 0) {
        scores.add(sum / n);
        lines.add('${mods[mi].$1}: ${(sum / n * 100).round()}%');
      }
    }
    final pct = scores.isEmpty ? 0 : (scores.reduce((a, b) => a + b) / scores.length * 100).round();
    Store.i.saveExam(widget.id, pct);
    final pass = pct >= ((widget.exam['passPercent'] ?? 60) as num);
    if (mounted) {
      setState(() {
        grading = false;
        result = '${pass ? 'Passed' : 'Not passed'}: $pct%\n\n${lines.join('\n')}';
      });
    }
  }

  @override
  void dispose() {
    clock?.cancel();
    hush();
    super.dispose();
  }

  Widget item(String key, J it) {
    final kind = it['kind'];
    final options = sl(it['options']);
    final max = (it['plays'] ?? 2) as int;
    return Glass(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (it['passage'] != null) ...[Text('${it['passage']}'), const SizedBox(height: 8)],
        if (kind == 'listen')
          FilledButton.tonalIcon(
              icon: const Icon(Icons.headphones),
              label: Text('Play audio (${max - (plays[key] ?? 0)}× left)'),
              onPressed: (plays[key] ?? 0) >= max
                  ? null
                  : () {
                      setState(() => plays[key] = (plays[key] ?? 0) + 1);
                      say('${it['audioText']}');
                    }),
        bold('${it['prompt']}', size: 14),
        if (it['hint'] != null) dim('${it['hint']}', size: 12),
        for (var o = 0; o < options.length; o++)
          Choice(text: options[o], selected: answers[key] == o, onTap: () => setState(() => answers[key] = o)),
        if (kind == 'write') ...[
          TextField(
              minLines: 4,
              maxLines: 12,
              decoration: const InputDecoration(border: OutlineInputBorder(), hintText: 'Schreiben Sie hier…'),
              onChanged: (v) => setState(() => answers[key] = v)),
          dim('${'${answers[key] ?? ''}'.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length} / ${it['minWords']} words', size: 12),
        ],
        if (kind == 'speak') ...[
          FilledButton.tonalIcon(
              icon: Icon(recording == key ? Icons.stop : Icons.mic),
              label: Text(recording == key ? 'Stop' : 'Record answer'),
              onPressed: () async {
                if (recording != null) return stopListening();
                final before = '${answers[key] ?? ''}';
                setState(() => recording = key);
                final ok = await listen((t) {
                  if (mounted) setState(() => answers[key] = '$before $t'.trim());
                }, () {
                  if (mounted) setState(() => recording = null);
                });
                if (!ok && mounted) setState(() => recording = null);
              }),
          if (answers[key] != null) dim('${answers[key]}'),
        ],
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (grading) return const Page(child: Center(child: CircularProgressIndicator()));
    if (result != null) {
      return Page(
          title: 'Result',
          child: ListView(padding: const EdgeInsets.all(16), children: [
            Glass(child: Text(result!, style: const TextStyle(fontSize: 18))),
            for (final n in notes) Glass(child: Text(n)),
            FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Done')),
          ]));
    }
    final mod = mods[m];
    final time = widget.timer && left > 0 ? '  ·  ${left ~/ 60}:${(left % 60).toString().padLeft(2, '0')}' : '';
    return Page(
      title: '${mod.$1}$time',
      child: ListView(key: ValueKey(m), padding: const EdgeInsets.all(16), children: [
        for (var si = 0; si < mod.$2.length; si++) ...[
          heading('${mod.$2[si]['name']}'),
          dim('${mod.$2[si]['instruction'] ?? ''}'),
          const SizedBox(height: 8),
          for (var ii = 0; ii < jl(mod.$2[si]['items']).length; ii++) item('$m.$si.$ii', jl(mod.$2[si]['items'])[ii]),
        ],
        FilledButton(onPressed: next, child: Text(m < mods.length - 1 ? 'Next module' : 'Submit exam')),
      ]),
    );
  }
}
