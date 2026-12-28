import 'package:flutter/material.dart' hide Page;
import 'legal.dart';
import 'screens/learn.dart';
import 'screens/practice.dart';
import 'screens/settings.dart';
import 'screens/tutor.dart';
import 'store.dart';
import 'ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Store.i.load();
  runApp(MaterialApp(
      title: 'RedeMut', debugShowCheckedModeBanner: false, theme: appTheme(), home: ListenableBuilder(
          listenable: Store.i,
          builder: (_, __) => Store.i.p.getBool('accepted_terms') == true ? const Shell() : const WelcomeScreen())));
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int tab = 0;
  static const items = [
    (Icons.school, 'Learn'),
    (Icons.style, 'Practice'),
    (Icons.call, 'Tutor'),
    (Icons.tune, 'Settings'),
  ];

  @override
  Widget build(BuildContext context) => Background(
        child: Scaffold(
          body: SafeArea(
            child: ListenableBuilder(
              listenable: Store.i,
              builder: (_, __) => const [LearnScreen(), PracticeScreen(), TutorScreen(), SettingsScreen()][tab],
            ),
          ),
          bottomNavigationBar: SafeArea(
            child: Container(
              margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                  color: Colors.white.withAlpha(20),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: Colors.white24)),
              child: Row(children: [
                for (var i = 0; i < items.length; i++)
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () => setState(() => tab = i),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 7),
                        decoration: BoxDecoration(
                            color: tab == i ? amber.withAlpha(40) : null, borderRadius: BorderRadius.circular(18)),
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          Icon(items[i].$1, color: tab == i ? amber : Colors.white60),
                          Text(items[i].$2, style: TextStyle(fontSize: 11, color: tab == i ? amber : Colors.white60)),
                        ]),
                      ),
                    ),
                  ),
              ]),
            ),
          ),
        ),
      );
}
