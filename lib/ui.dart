import 'package:flutter/material.dart';

const amber = Color(0xFFF7B955);
const good = Color(0xFF6FE3A5);

ThemeData appTheme() => ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: const ColorScheme.dark(
          primary: amber, onPrimary: Colors.black, secondary: amber, surface: Color(0xFF221a2a)),
      scaffoldBackgroundColor: Colors.transparent,
      appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          titleTextStyle: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
    );

class Background extends StatelessWidget {
  const Background({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(color: Color(0xFF150f1c)),
        child: Container(
          decoration: const BoxDecoration(
              gradient: RadialGradient(center: Alignment(-1, -1), radius: 1.1, colors: [Color(0xCC1f6b4a), Color(0x001f6b4a)])),
          child: Container(
            decoration: const BoxDecoration(
                gradient: RadialGradient(center: Alignment(1.2, 0), radius: 1.1, colors: [Color(0x99802a55), Color(0x00802a55)])),
            child: Container(
              decoration: const BoxDecoration(
                  gradient: RadialGradient(center: Alignment(-0.8, 1.1), radius: 1.0, colors: [Color(0x886b4424), Color(0x006b4424)])),
              child: child,
            ),
          ),
        ),
      );
}

/// A full page with the gradient behind it.
class Page extends StatelessWidget {
  const Page({super.key, this.title, required this.child});
  final String? title;
  final Widget child;
  @override
  Widget build(BuildContext context) => Background(
        child: Scaffold(
          appBar: title == null ? null : AppBar(title: Text(title!)),
          body: SafeArea(child: child),
        ),
      );
}

class Glass extends StatelessWidget {
  const Glass({super.key, required this.child, this.onTap, this.tint, this.padding = const EdgeInsets.all(14)});
  final Widget child;
  final VoidCallback? onTap;
  final Color? tint;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Material(
          color: tint ?? Colors.white.withAlpha(20),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18), side: BorderSide(color: Colors.white.withAlpha(30))),
          clipBehavior: Clip.antiAlias,
          child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
        ),
      );
}

Widget heading(String t) => Padding(
    padding: const EdgeInsets.only(top: 12, bottom: 10),
    child: Text(t, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)));

Widget dim(String t, {double size = 13}) => Text(t, style: TextStyle(fontSize: size, color: Colors.white70));

Widget bold(String t, {double size = 15}) => Text(t, style: TextStyle(fontSize: size, fontWeight: FontWeight.w600));

Widget chip(String t, {Color? color}) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: color ?? Colors.white12, borderRadius: BorderRadius.circular(20)),
      child: Text(t, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
    );

void toast(BuildContext c, String m) => ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));

Future<void> go(BuildContext c, Widget w) => Navigator.of(c).push(MaterialPageRoute(builder: (_) => w));
