import 'package:flutter/material.dart' hide Page;
import '../store.dart';
import '../ui.dart';
import 'exam.dart';
import 'lesson.dart';

class LearnScreen extends StatelessWidget {
  const LearnScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = Store.i;
    final mine = s.level(s.myLevel);
    final lessons = jl(mine['lessons']);
    final next = lessons.firstWhere((l) => !s.done.contains(l['id']), orElse: () => lessons.first);
    return ListView(padding: const EdgeInsets.all(16), children: [
      Row(children: [
        const Expanded(child: Text('Deutsch lernen', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800))),
        PopupMenuButton<String>(
          onSelected: (v) => s.set('my_level', v),
          itemBuilder: (_) => [for (final c in levelCodes) PopupMenuItem(value: c, child: Text(c))],
          child: chip('My level ${s.myLevel} ▾', color: amber.withAlpha(50)),
        ),
      ]),
      const SizedBox(height: 8),
      dim('Every level is open — start wherever you are. Your progress is saved on this phone.'),
      const SizedBox(height: 12),
      Glass(
        tint: amber.withAlpha(60),
        onTap: () => go(context, LessonScreen(level: mine, lesson: next)),
        child: Row(children: [
          const CircleAvatar(backgroundColor: amber, child: Icon(Icons.play_arrow, color: Colors.black)),
          const SizedBox(width: 12),
          Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            dim('Continue ${s.myLevel}', size: 12),
            bold('${next['title']}'),
            dim('${s.doneIn(mine)} of ${lessons.length} lessons done', size: 12),
          ])),
          const Icon(Icons.chevron_right),
        ]),
      ),
      heading('All levels'),
      for (final l in s.levels)
        Glass(
          onTap: () => go(context, LevelScreen(level: l)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              CircleAvatar(backgroundColor: Colors.white12, child: bold('${l['code']}', size: 13)),
              const SizedBox(width: 12),
              Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                bold('${l['title']}'),
                dim('${l['cefr']}', size: 12),
              ])),
              if (l['code'] == s.myLevel) chip('YOU', color: amber.withAlpha(70)),
              const Icon(Icons.chevron_right),
            ]),
            const SizedBox(height: 10),
            dim('${l['summary']}', size: 12),
            const SizedBox(height: 10),
            Wrap(spacing: 8, children: [
              chip('${s.doneIn(l)} / ${jl(l['lessons']).length} lessons'),
              chip(s.examScore('${l['code']}_level') == null
                  ? 'Exam not taken'
                  : 'Exam ${s.examScore('${l['code']}_level')}%'),
            ]),
          ]),
        ),
    ]);
  }
}

class LevelScreen extends StatelessWidget {
  const LevelScreen({super.key, required this.level});
  final J level;

  @override
  Widget build(BuildContext context) => Page(
        title: '${level['title']}',
        child: ListenableBuilder(
          listenable: Store.i,
          builder: (context, _) {
            final s = Store.i;
            final code = '${level['code']}';
            final lessons = jl(level['lessons']);
            final mocks = jl(level['mockExams']);
            return ListView(padding: const EdgeInsets.all(16), children: [
              Glass(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  bold('After this level you can:'),
                  const SizedBox(height: 8),
                  for (final c in sl(level['canDo']))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Icon(Icons.check_circle_outline, size: 16, color: good),
                        const SizedBox(width: 8),
                        Expanded(child: dim(c)),
                      ]),
                    ),
                  FilledButton.tonal(
                      onPressed: s.myLevel == code ? null : () => s.set('my_level', code),
                      child: Text(s.myLevel == code ? 'This is your level' : 'Set $code as my level')),
                ]),
              ),
              heading('Lessons'),
              for (var i = 0; i < lessons.length; i++)
                Glass(
                  onTap: () => go(context, LessonScreen(level: level, lesson: lessons[i])),
                  child: Row(children: [
                    CircleAvatar(
                        backgroundColor: amber.withAlpha(40),
                        child: s.done.contains(lessons[i]['id'])
                            ? const Icon(Icons.check, color: good)
                            : Text('${i + 1}')),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      bold('${lessons[i]['title']}'),
                      dim('${lessons[i]['goal']}'),
                    ])),
                    const Icon(Icons.chevron_right),
                  ]),
                ),
              heading('Exam practice'),
              dim('Tip: finish the lessons first (${s.doneIn(level)}/${lessons.length} done). You can still try an exam any time to see where you stand.'),
              const SizedBox(height: 10),
              if (level['examGuide'] != null)
                Glass(
                  padding: EdgeInsets.zero,
                  child: ExpansionTile(
                      shape: const Border(),
                      leading: const Icon(Icons.info_outline),
                      title: Text('How a $code exam works'),
                      children: [Padding(padding: const EdgeInsets.all(16), child: dim('${level['examGuide']}'))]),
                ),
              if (level['exam'] != null)
                _examTile(context, 'Level exam', 'Exam-style practice', Icons.assignment,
                    ExamIntro(exam: Map<String, dynamic>.from(level['exam'] as Map), id: '${code}_level', timed: false)),
              for (var i = 0; i < mocks.length; i++)
                _examTile(context, 'Exam simulation ${i + 1}', 'Full timed exam', Icons.timer,
                    ExamIntro(exam: mocks[i], id: '${code}_sim${i + 1}', timed: true)),
            ]);
          },
        ),
      );

  Widget _examTile(BuildContext c, String t, String sub, IconData icon, Widget page) => Glass(
        onTap: () => go(c, page),
        child: Row(children: [
          Icon(icon, color: amber),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [bold(t), dim(sub)])),
          const Icon(Icons.chevron_right),
        ]),
      );
}
