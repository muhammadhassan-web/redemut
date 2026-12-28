import 'package:flutter/material.dart' hide Page;
import '../gemini.dart';
import '../speech.dart';
import '../store.dart';
import '../ui.dart';
import 'tutor.dart';

class LessonScreen extends StatefulWidget {
  const LessonScreen({super.key, required this.level, required this.lesson});
  final J level, lesson;
  @override
  State<LessonScreen> createState() => _LessonState();
}

class _LessonState extends State<LessonScreen> {
  final Map<int, int> picked = {};
  bool checked = false, words = false;

  @override
  void dispose() {
    hush();
    super.dispose();
  }

  Widget speaker(String de) =>
      IconButton(icon: const Icon(Icons.volume_up, size: 20), onPressed: () => say(de));

  Widget pairs(List<J> items) => Glass(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        child: Column(children: [
          for (final v in items)
            Row(children: [
              Expanded(
                  child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [bold('${v['de']}', size: 14), dim('${v['en']}', size: 12)]),
              )),
              speaker('${v['de']}'),
            ]),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final l = widget.lesson;
    final code = '${widget.level['code']}';
    final vocab = jl(l['vocab']), phrases = jl(l['phrases']), quiz = jl(l['quiz']), questions = sl(l['speak']);
    final right = quiz.asMap().entries.where((e) => picked[e.key] == e.value['answer']).length;
    return Page(
      title: '$code · ${l['title']}',
      child: ListView(padding: const EdgeInsets.all(16), children: [
        Glass(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [bold('Grammar'), const SizedBox(height: 6), Text('${l['grammar']}')])),
        heading('Vocabulary'),
        pairs(vocab),
        heading('Phrases'),
        pairs(phrases),
        heading('Speak it'),
        dim('Listen, then tap the mic and say the sentence. Green words were understood.'),
        const SizedBox(height: 10),
        for (final p in phrases) SpeakCard(key: ValueKey('p${p['de']}'), text: '${p['de']}', sub: '${p['en']}'),
        TextButton(
            onPressed: () => setState(() => words = !words),
            child: Text(words ? 'Hide word drill' : 'Say every word (${vocab.length})')),
        if (words)
          for (final v in vocab) SpeakCard(key: ValueKey('v${v['de']}'), text: '${v['de']}', sub: '${v['en']}'),
        if (questions.isNotEmpty) ...[
          heading('Answer out loud'),
          dim('Like in a speaking exam: answer each question in full sentences.'),
          const SizedBox(height: 10),
          for (final q in questions) SpeakCard(key: ValueKey('q$q'), text: q, question: true, level: code),
        ],
        Glass(
          tint: amber.withAlpha(45),
          onTap: () => go(context, Page(title: 'Role-play', child: TutorScreen(scenario: '${l['roleplay']}', level: code))),
          child: Column(children: [bold('Role-play on a live call'), dim('${l['roleplay']}')]),
        ),
        heading('Quick check'),
        for (var i = 0; i < quiz.length; i++)
          Glass(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              bold('${i + 1}. ${quiz[i]['q']}', size: 14),
              for (var o = 0; o < sl(quiz[i]['options']).length; o++)
                Choice(
                    text: sl(quiz[i]['options'])[o],
                    selected: picked[i] == o,
                    color: !checked
                        ? null
                        : o == quiz[i]['answer']
                            ? good
                            : picked[i] == o
                                ? Colors.redAccent
                                : null,
                    onTap: () => setState(() {
                          picked[i] = o;
                          checked = false;
                        })),
              if (checked) dim('${quiz[i]['explain']}', size: 12),
            ]),
          ),
        if (checked) Center(child: bold('$right / ${quiz.length} correct')),
        OutlinedButton(onPressed: () => setState(() => checked = true), child: const Text('Check answers')),
        const SizedBox(height: 8),
        FilledButton(
            onPressed: () {
              Store.i.markDone('${l['id']}');
              toast(context, 'Lesson marked as done');
              Navigator.pop(context);
            },
            child: const Text('Mark lesson as done')),
      ]),
    );
  }
}

class Choice extends StatelessWidget {
  const Choice({super.key, required this.text, required this.selected, this.color, required this.onTap});
  final String text;
  final bool selected;
  final Color? color;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Row(children: [
            Icon(selected ? Icons.radio_button_checked : Icons.radio_button_off,
                size: 20, color: color ?? (selected ? amber : Colors.white54)),
            const SizedBox(width: 10),
            Expanded(child: Text(text, style: TextStyle(color: color))),
          ]),
        ),
      );
}

class SpeakCard extends StatefulWidget {
  const SpeakCard({super.key, required this.text, this.sub, this.question = false, this.level = 'A1'});
  final String text, level;
  final String? sub;
  final bool question;
  @override
  State<SpeakCard> createState() => _SpeakState();
}

class _SpeakState extends State<SpeakCard> {
  String heard = '', feedback = '';
  bool on = false;

  Future<void> mic() async {
    if (on) return stopListening();
    setState(() {
      on = true;
      heard = '';
      feedback = '';
    });
    final ok = await listen((t) {
      if (mounted) setState(() => heard = t);
    }, () async {
      if (!mounted) return;
      setState(() => on = false);
      if (widget.question && heard.isNotEmpty && Store.i.hasAi) {
        setState(() => feedback = 'Checking…');
        try {
          final f = await askGemini(
              'You are a friendly German teacher for a CEFR ${widget.level} learner. The learner answered a speaking task; you get the speech-recognition transcript. In at most 3 short lines of English: say if the answer fits the task, correct the German (write the corrected sentence in German), and give one tip. No markdown.',
              'Task: ${widget.text}\nAnswer: $heard');
          if (mounted) setState(() => feedback = f);
        } catch (e) {
          if (mounted) setState(() => feedback = '$e');
        }
      }
    });
    if (!ok && mounted) {
      setState(() => on = false);
      toast(context, 'Speech recognition is not available. Allow the microphone.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final said = norm(heard).split(' ').toSet();
    return Glass(
      padding: const EdgeInsets.fromLTRB(14, 8, 6, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Text.rich(TextSpan(children: [
              for (final w in widget.text.split(' '))
                TextSpan(
                    text: '$w ',
                    style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: !widget.question && heard.isNotEmpty && said.contains(norm(w)) ? good : null)),
            ])),
          ),
          IconButton(icon: const Icon(Icons.volume_up, size: 20), onPressed: () => say(widget.text)),
          if (!widget.question)
            IconButton(icon: const Icon(Icons.slow_motion_video, size: 20), onPressed: () => say(widget.text, slow: true)),
          IconButton.filledTonal(
              icon: Icon(on ? Icons.stop : Icons.mic, size: 20, color: on ? amber : null), onPressed: mic),
        ]),
        if (widget.sub != null) dim(widget.sub!, size: 12),
        if (heard.isNotEmpty) dim('You said: $heard', size: 12),
        if (feedback.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(feedback)),
      ]),
    );
  }
}
