import 'package:flutter/material.dart' hide Page;
import '../speech.dart';
import '../store.dart';
import '../ui.dart';

class PracticeScreen extends StatefulWidget {
  const PracticeScreen({super.key});
  @override
  State<PracticeScreen> createState() => _PracticeState();
}

class _PracticeState extends State<PracticeScreen> {
  List<J> deck = [];
  String level = '';
  int index = 0, known = 0;
  bool shown = false;

  void build20() {
    level = Store.i.myLevel;
    final all = [for (final l in jl(Store.i.level(level)['lessons'])) ...jl(l['vocab'])]..shuffle();
    // Words marked "Again" come back first.
    final box = Store.i.p.getStringList('word_box') ?? [];
    all.sort((a, b) => (box.contains(a['de']) ? 0 : 1) - (box.contains(b['de']) ? 0 : 1));
    deck = all.take(20).toList()..shuffle();
    index = 0;
    known = 0;
    shown = false;
  }

  void reveal() {
    setState(() => shown = true);
    say('${deck[index]['de']}');
  }

  void answer(bool got) {
    final de = '${deck[index]['de']}';
    final box = [...Store.i.p.getStringList('word_box') ?? <String>[]]..remove(de);
    if (!got) box.add(de);
    Store.i.p.setStringList('word_box', box);
    setState(() {
      if (got) known++;
      index++;
      shown = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (level != Store.i.myLevel) build20();
    if (index >= deck.length) {
      return Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
        bold('Round finished: $known / ${deck.length}', size: 20),
        const SizedBox(height: 16),
        FilledButton(onPressed: () => setState(build20), child: const Text('New round')),
      ]));
    }
    final card = deck[index];
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(children: [
        Row(children: [
          Expanded(child: LinearProgressIndicator(value: (index + 1) / deck.length)),
          const SizedBox(width: 10),
          chip('${index + 1} / ${deck.length}'),
        ]),
        const SizedBox(height: 12),
        Expanded(
          child: SizedBox(
            width: double.infinity,
            child: Glass(
              onTap: shown ? null : reveal,
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text('${card['de']}',
                    textAlign: TextAlign.center, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
                if (!shown) ...[const SizedBox(height: 14), dim('Tap to reveal', size: 12)],
                if (shown) ...[
                  const Divider(height: 40),
                  Text('${card['en']}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 19)),
                  TextButton.icon(
                      onPressed: () => say('${card['de']}'),
                      icon: const Icon(Icons.volume_up),
                      label: const Text('Hear again')),
                ],
              ]),
            ),
          ),
        ),
        if (!shown)
          FilledButton(onPressed: reveal, child: const Text('Reveal'))
        else
          Row(children: [
            Expanded(child: OutlinedButton(onPressed: () => answer(false), child: const Text('Again'))),
            const SizedBox(width: 10),
            Expanded(child: FilledButton(onPressed: () => answer(true), child: const Text('Got it'))),
          ]),
      ]),
    );
  }
}
