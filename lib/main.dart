import 'package:flutter/material.dart';

import 'chat.dart';
import 'cours.dart';
import 'store.dart';
import 'theme.dart';

void main() {
  runApp(MaterialApp(
    title: 'AlgoMentor',
    debugShowCheckedModeBanner: false,
    theme: buildTheme(),
    home: const Splash(),
  ));
}

class Splash extends StatefulWidget {
  const Splash({super.key});
  @override
  State<Splash> createState() => _SplashState();
}

class _SplashState extends State<Splash> {
  String? error;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    setState(() => error = null);
    try {
      final minimum = Future<void>.delayed(const Duration(milliseconds: 1600));
      final cours = await Cours.load();
      final store = Store();
      await store.load();
      await minimum;
      if (!mounted) return;
      await Navigator.pushReplacement(
          context,
          PageRouteBuilder<void>(
            pageBuilder: (_, __, ___) =>
                ChatScreen(cours: cours, store: store),
            transitionsBuilder: (_, a, __, child) =>
                FadeTransition(opacity: a, child: child),
          ));
    } catch (e) {
      if (mounted) setState(() => error = 'Démarrage impossible : $e');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFF1F1438),
        body: Center(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutBack,
            builder: (_, v, child) => Opacity(
              opacity: v.clamp(0, 1).toDouble(),
              child: Transform.scale(scale: 0.7 + 0.3 * v, child: child),
            ),
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Image.asset('assets/logo.png', height: 260),
                const SizedBox(height: 24),
                const Text('Ton tuteur d\'algorithmique',
                    style: TextStyle(color: Colors.white, fontSize: 16)),
                const SizedBox(height: 24),
                if (error == null)
                  const SizedBox(
                      width: 120,
                      child: LinearProgressIndicator(color: C.amber))
                else ...[
                  Text(error!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white)),
                  FilledButton(
                      onPressed: _start, child: const Text('Réessayer')),
                ],
              ]),
            ),
          ),
        ),
      );
}
