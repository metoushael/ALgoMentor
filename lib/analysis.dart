import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'interp.dart' as ip;
import 'theme.dart';

enum InputKind { n, random, ascending, descending }

const kindLabels = {
  InputKind.n: 'n seulement',
  InputKind.random: 'n puis n valeurs au hasard',
  InputKind.ascending: 'n puis valeurs croissantes',
  InputKind.descending: 'n puis valeurs décroissantes',
};

List<String> makeInputs(InputKind k, int n) {
  final r = math.Random(42);
  switch (k) {
    case InputKind.n:
      return ['$n'];
    case InputKind.random:
      return ['$n', for (var i = 0; i < n; i++) '${r.nextInt(100)}'];
    case InputKind.ascending:
      return ['$n', for (var i = 0; i < n; i++) '$i'];
    case InputKind.descending:
      return ['$n', for (var i = 0; i < n; i++) '${n - 1 - i}'];
  }
}

class Sample {
  Sample(this.n, this.ops, this.error);
  final int n;
  final int? ops;
  final String? error;
}

Sample measureOne(String code, int n, InputKind k) {
  final res = ip.runProgram(code.replaceAll('{n}', '$n'),
      inputs: makeInputs(k, n));
  return Sample(n, res.error == null ? res.ops : null, res.error);
}

class Verdict {
  Verdict(this.label, this.cv, this.doubling);
  final String label;
  final double cv;
  final double? doubling;
}

const modelNames = [
  'O(1)', 'O(log n)', 'O(n)', 'O(n log n)', 'O(n²)', 'O(n³)', 'O(2ⁿ)',
];

double _log2(num x) => math.log(x) / math.ln2;

double _model(int k, int n) {
  switch (k) {
    case 0:
      return 1;
    case 1:
      return _log2(n);
    case 2:
      return n.toDouble();
    case 3:
      return n * _log2(n);
    case 4:
      return n.toDouble() * n;
    case 5:
      return n.toDouble() * n * n;
    default:
      return n > 60 ? double.infinity : math.pow(2, n).toDouble();
  }
}

/// Cherche le modèle dont le rapport ops / f(n) varie le moins.
Verdict? classify(List<Sample> samples) {
  final ok = samples.where((s) => s.ops != null && s.n >= 2).toList();
  if (ok.length < 3) return null;
  final pts = ok.sublist(math.max(0, ok.length - 4));
  var best = 0;
  var bestCv = double.infinity;
  for (var k = 0; k < modelNames.length; k++) {
    final ratios = [for (final p in pts) p.ops! / _model(k, p.n)];
    if (ratios.any((r) => r.isNaN || r.isInfinite)) continue;
    final mean = ratios.reduce((a, b) => a + b) / ratios.length;
    if (mean <= 0) continue;
    final variance =
        ratios.map((r) => (r - mean) * (r - mean)).reduce((a, b) => a + b) /
            ratios.length;
    final cv = math.sqrt(variance) / mean;
    if (cv < bestCv - 0.02) {
      best = k;
      bestCv = cv;
    }
  }
  final d = <double>[];
  for (var i = 1; i < ok.length; i++) {
    if (ok[i].n == 2 * ok[i - 1].n && ok[i - 1].ops! > 0) {
      d.add(ok[i].ops! / ok[i - 1].ops!);
    }
  }
  return Verdict(modelNames[best], bestCv,
      d.isEmpty ? null : d.reduce((a, b) => a + b) / d.length);
}

class AnalysisScreen extends StatefulWidget {
  const AnalysisScreen({super.key, required this.code});
  final String code;
  @override
  State<AnalysisScreen> createState() => _AnalysisScreenState();
}

class _AnalysisScreenState extends State<AnalysisScreen> {
  final sizes = TextEditingController(text: '10 20 40 80 160 320');
  InputKind kind = InputKind.n;
  List<Sample> samples = [];
  Verdict? verdict;
  bool running = false;
  String? message;

  @override
  void dispose() {
    sizes.dispose();
    super.dispose();
  }

  Future<void> _measure() async {
    final ns = <int>{
      for (final s in ip.splitInputs(sizes.text))
        if (int.tryParse(s) != null && int.parse(s) >= 1 && int.parse(s) <= 5000)
          int.parse(s),
    }.toList()
      ..sort();
    if (ns.length < 3 || ns.length > 8) {
      setState(() => message = 'Donne entre 3 et 8 valeurs de n (de 1 à 5000).');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      running = true;
      message = null;
      samples = [];
      verdict = null;
    });
    final out = <Sample>[];
    for (final n in ns) {
      await Future<void>.delayed(Duration.zero);
      out.add(measureOne(widget.code, n, kind));
      if (!mounted) return;
    }
    final v = classify(out);
    final failed = out.where((s) => s.error != null).toList();
    setState(() {
      samples = out;
      verdict = v;
      running = false;
      message = failed.isEmpty
          ? (v == null ? 'Pas assez de mesures valides.' : null)
          : 'Pour n = ${failed.first.n} : ${failed.first.error}';
    });
  }

  @override
  Widget build(BuildContext context) {
    final maxOps = samples
        .map((s) => s.ops ?? 0)
        .fold<int>(1, (a, b) => b > a ? b : a);
    return Scaffold(
      appBar: AppBar(title: const Text('Complexité mesurée')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: ListView(padding: const EdgeInsets.all(16), children: [
              Text(
                  'L\'application exécute ton algorithme (celui de l\'éditeur) '
                  'pour plusieurs tailles n et compte les opérations. '
                  'Écris {n} dans ton code pour y mettre la taille, ou utilise « Lire(n) ».',
                  style: TextStyle(color: C.text2)),
              const SizedBox(height: 16),
              TextField(
                  controller: sizes,
                  decoration: const InputDecoration(
                      labelText: 'Valeurs de n (3 à 8, séparées par des espaces)')),
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final k in InputKind.values)
                  ChoiceChip(
                      label: Text(kindLabels[k]!),
                      selected: kind == k,
                      onSelected: (_) => setState(() => kind = k)),
              ]),
              const SizedBox(height: 16),
              FilledButton.icon(
                  onPressed: running ? null : _measure,
                  icon: const Icon(Icons.speed),
                  label: Text(running ? 'Mesure…' : 'Mesurer')),
              if (message != null)
                Container(
                  margin: const EdgeInsets.only(top: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                      color: C.errorBox,
                      borderRadius: BorderRadius.circular(14)),
                  child: Text(message!),
                ),
              if (verdict != null)
                Container(
                  margin: const EdgeInsets.only(top: 16),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                      color: C.card, borderRadius: BorderRadius.circular(20)),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Croissance observée : ${verdict!.label}',
                            style: Theme.of(context).textTheme.titleLarge),
                        if (verdict!.doubling != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                                'Quand n double, les opérations sont multipliées par ≈ '
                                '${verdict!.doubling!.toStringAsFixed(2)} '
                                '(≈2 : linéaire, ≈4 : quadratique, ≈1 : constant).'),
                          ),
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                              'C\'est une estimation sur ces entrées précises. '
                              'Le meilleur et le pire cas peuvent différer : '
                              'essaie « croissantes » et « décroissantes ». '
                              'Pour ton examen, justifie toujours par le calcul du cours.',
                              style: TextStyle(color: C.text2, fontSize: 13)),
                        ),
                      ]),
                ),
              const SizedBox(height: 16),
              for (final s in samples)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(children: [
                    SizedBox(
                        width: 64,
                        child: Text('n = ${s.n}',
                            style: const TextStyle(fontWeight: FontWeight.w600))),
                    Expanded(
                      child: LinearProgressIndicator(
                          value: s.ops == null ? 0 : s.ops! / maxOps,
                          minHeight: 10,
                          color: C.amber,
                          borderRadius: BorderRadius.circular(6)),
                    ),
                    SizedBox(
                        width: 90,
                        child: Text(s.ops == null ? 'erreur' : '${s.ops}',
                            textAlign: TextAlign.right)),
                  ]),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}
