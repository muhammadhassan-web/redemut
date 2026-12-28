import 'package:flutter/material.dart' hide Page;
import 'package:url_launcher/url_launcher.dart';
import 'store.dart';
import 'ui.dart';

const contact = 'muhammadhassan2326@gmail.com';
const updated = '28 December 2026';

const privacy = <(String, String)>[
  ('In short', 'RedeMut has no account, no ads, no analytics and no tracking. The developer, Muhammad Hassan, runs no server and receives none of your data. If you use the AI and voice features, what you say or type is sent to Google to create the reply.'),
  ('What is stored on your phone', 'Lesson progress, exam scores, flashcard words, your settings (including the names you enter) and, if you add one, your Google Gemini API key. The key is stored encrypted. The app does not include this data in Android backups.'),
  ('AI and voice features (optional)', 'These work only with your own Gemini API key. During a live call your microphone audio is streamed to the Google Gemini API and the reply comes back. The app does not save the audio. Exam grading, speaking feedback, translations and typed messages send that text to the Gemini API. Speaking practice uses the speech service of your phone, which may process audio on Google servers.'),
  ('Google terms', 'Requests use your own API key, so the terms and privacy policy of Google apply to that data. On the free tier Google may use the content to improve its products, and people may review it. Do not say or type personal or confidential information.'),
  ('Microphone', 'Used only while you practise, record an exam answer, run a call or the mic check. You can withdraw the permission in Android Settings, under Apps.'),
  ('Sharing', 'Your data is not sold. The only third party involved is Google, as described here.'),
  ('Children', 'The app is not directed at children under 13 (under 16 in the EEA). The AI features need a Gemini API key, so you must meet the age requirements of Google for that service.'),
  ('Your choices', 'In Settings you can turn AI features off, remove your API key, or delete all your data. Uninstalling the app also removes its data.'),
  ('Changes and contact', 'A new version of this policy will appear in the app with a new date. Questions: $contact'),
];

const terms = <(String, String)>[
  ('Agreement', 'RedeMut is provided by Muhammad Hassan. By using the app you accept these terms. If you do not accept them, do not use the app.'),
  ('Licence', '© 2026 Muhammad Hassan. All rights reserved. You may use the app for your own personal language learning. You may not copy, republish, resell or redistribute the app or its content, or extract the content to build another product.'),
  ('Your API key', 'AI features use your own Google Gemini API key. You are responsible for keeping it private, for following the terms of Google, and for any usage limits or charges on your Google account.'),
  ('AI content', 'Replies and feedback are generated automatically and can be wrong, incomplete or inappropriate. Do not rely on them for anything important. You can report a reply with the flag on a tutor message or from Settings.'),
  ('Not an official exam provider', 'RedeMut is independent. It is not affiliated with or endorsed by the Goethe-Institut, telc, ÖSD, the TestDaF-Institut or any other exam provider. The exam practice is original and scores do not predict or guarantee official results.'),
  ('Acceptable use', 'Do not use the app or its tutor for anything unlawful or harmful.'),
  ('No warranty', 'The app is provided as it is, without any warranty. It may contain errors or stop working, for example when Google changes its services. As far as the law allows, the developer is not liable for any loss caused by using it.'),
  ('Law', 'These terms are governed by the law of Pakistan. Mandatory consumer rights in your country still apply.'),
  ('Changes and contact', 'Updated terms will appear in the app with a new date. Questions: $contact'),
];

Future<void> report(BuildContext context, String message) async {
  final uri = Uri.parse(
      'mailto:$contact?subject=${Uri.encodeComponent('RedeMut: report AI content')}&body=${Uri.encodeComponent(message)}');
  final ok = await launchUrl(uri);
  if (!ok && context.mounted) toast(context, 'No email app found. Write to $contact');
}

class LegalScreen extends StatelessWidget {
  const LegalScreen({super.key, required this.title, required this.parts});
  final String title;
  final List<(String, String)> parts;
  @override
  Widget build(BuildContext context) => Page(
        title: title,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          dim('Last updated $updated'),
          for (final p in parts) ...[heading(p.$1), Text(p.$2)],
        ]),
      );
}

void openPrivacy(BuildContext c) => go(c, const LegalScreen(title: 'Privacy Policy', parts: privacy));
void openTerms(BuildContext c) => go(c, const LegalScreen(title: 'Terms and Conditions', parts: terms));

/// First start: the user accepts the terms before using the app.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});
  @override
  Widget build(BuildContext context) => Page(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Text('RedeMut', textAlign: TextAlign.center, style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800)),
            const SizedBox(height: 16),
            const Text('Your progress stays on this phone. AI features send what you say or type to Google Gemini.',
                textAlign: TextAlign.center),
            const SizedBox(height: 16),
            TextButton(onPressed: () => openTerms(context), child: const Text('Terms and Conditions')),
            TextButton(onPressed: () => openPrivacy(context), child: const Text('Privacy Policy')),
            const SizedBox(height: 16),
            FilledButton(
                onPressed: () => Store.i.set('accepted_terms', true),
                child: const Text('I agree and continue')),
          ]),
        ),
      );
}
