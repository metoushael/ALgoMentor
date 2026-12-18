import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'analysis.dart';
import 'interp.dart' as ip;
import 'trace.dart';
import 'theme.dart';

const _examples = [
  (
    'Minimum d\'un tableau',
    '5 8 3 9 1 7',
    '''Algorithme minimum
Variables
  T : Tableau
  i, n, Min : Entier
Début
  Ecrire("Taille du tableau : ")
  Lire(n)
  Pour i ← 0 à n - 1 pas 1 Faire
    Lire(T(i))
  Fin Pour
  Min ← T(0)
  Pour i ← 1 à n - 1 pas 1 Faire
    Si Min > T(i) Alors
      Min ← T(i)
    Fin Si
  Fin Pour
  Ecrire("Le minimum est : ", Min)
Fin
'''
  ),
  (
    'Tri par insertion',
    '',
    '''Algorithme TriInsertion
Début
  T ← [7, 3, 5, 2, 6]
  n ← 5
  Pour i ← 1 à n - 1 pas 1 Faire
    cle ← T[i]
    j ← i - 1
    Tant que j >= 0 et T[j] > cle Faire
      T[j + 1] ← T[j]
      j ← j - 1
    Fin Tant que
    T[j + 1] ← cle
  Fin Pour
  Ecrire("Tableau trié : ", T)
Fin
'''
  ),
  (
    'Fonction récursive',
    '',
    '''Fonction fn(n : Entier) : Entier
Début
  Si n <= 0 Alors
    Retourne 1
  Fin Si
  Retourne fn(n - 1) + fn(n - 2)
Fin

Ecrire("fn(5) = ", fn(5))
'''
  ),
  (
    'Boucle en O(log n)',
    '64',
    '''Algorithme logarithme
Début
  Lire(n)
  k ← 0
  Pour i ← 1 à n pas i * 2 Faire
    k ← k + 1
  Fin Pour
  Ecrire("Nombre de tours : ", k)
Fin
'''
  ),
];

const _snippets = [
  ('←', '← '),
  ('à', ' à '),
  ('≤', ' ≤ '),
  ('≥', ' ≥ '),
  ('≠', ' ≠ '),
  ('Pour', 'Pour i ← 1 à n pas 1 Faire\n  \nFin Pour\n'),
  ('Si', 'Si condition Alors\n  \nFin Si\n'),
  ('Tant que', 'Tant que condition Faire\n  \nFin Tant que\n'),
  ('Ecrire', 'Ecrire("")'),
  ('Lire', 'Lire()'),
];

class EditorScreen extends StatefulWidget {
  const EditorScreen({super.key, this.initial});
  final String? initial;
  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  final code = TextEditingController();
  final inputs = TextEditingController();
  ip.RunResult? result;
  List<String> shownLines = [];

  @override
  void initState() {
    super.initState();
    code.text = _examples[0].$3;
    inputs.text = _examples[0].$2;
    if (widget.initial != null) {
      code.text = widget.initial!;
      inputs.text = '';
    } else {
      _load();
    }
  }

  Future<void> _load() async {
    try {
      final p = await SharedPreferences.getInstance();
      final c = p.getString('editor_code');
      if (c != null && mounted) {
        code.text = c;
        inputs.text = p.getString('editor_inputs') ?? '';
      }
    } catch (_) {}
  }

  Future<void> _save() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString('editor_code', code.text);
      await p.setString('editor_inputs', inputs.text);
    } catch (_) {}
  }

  @override
  void dispose() {
    _save();
    code.dispose();
    inputs.dispose();
    super.dispose();
  }

  void _run() {
    FocusScope.of(context).unfocus();
    final r = ip.runProgram(code.text, inputs: ip.splitInputs(inputs.text));
    setState(() {
      result = r;
      shownLines = code.text.split('\n');
    });
    _save();
  }

  void _trace() {
    FocusScope.of(context).unfocus();
    final r = ip.runProgram(code.text,
        inputs: ip.splitInputs(inputs.text), trace: true);
    _save();
    Navigator.push(
        context,
        MaterialPageRoute<void>(
            builder: (_) => TraceScreen(code: code.text, result: r)));
  }

  void _analyse() {
    _save();
    Navigator.push(context,
        MaterialPageRoute<void>(builder: (_) => AnalysisScreen(code: code.text)));
  }

  void _insert(String s) {
    final v = code.value;
    final sel = v.selection;
    final start = sel.isValid ? sel.start : v.text.length;
    final end = sel.isValid ? sel.end : start;
    code.value = TextEditingValue(
      text: v.text.replaceRange(start, end, s),
      selection: TextSelection.collapsed(offset: start + s.length),
    );
  }

  Widget _result(ip.RunResult r) {
    final line = r.errorLine;
    final text = line != null && line >= 1 && line <= shownLines.length
        ? shownLines[line - 1].trim()
        : null;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (r.error != null)
        Container(
          padding: const EdgeInsets.all(12),
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
              color: C.errorBox, borderRadius: BorderRadius.circular(14)),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SelectableText(
                    line != null ? 'Ligne $line : ${r.error}' : '${r.error}'),
                if (text != null && text.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(text,
                        style: const TextStyle(fontFamily: 'monospace')),
                  ),
              ]),
        ),
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: const Color(0xFF1F1B14),
            borderRadius: BorderRadius.circular(14)),
        child: SelectableText(
          r.output.isEmpty ? '(aucune sortie)' : r.output.join('\n'),
          style: const TextStyle(
              fontFamily: 'monospace', color: Colors.white, height: 1.5),
        ),
      ),
      Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(
            'Opérations comptées : ${r.ops} · Étapes : ${r.steps}'
            '${r.truncated ? " · sortie tronquée" : ""}',
            style: TextStyle(color: C.text2, fontSize: 13)),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Éditeur'), actions: [
          PopupMenuButton<int>(
            tooltip: 'Exemples',
            icon: const Icon(Icons.library_books_outlined),
            onSelected: (i) => setState(() {
              code.text = _examples[i].$3;
              inputs.text = _examples[i].$2;
              result = null;
            }),
            itemBuilder: (_) => [
              for (var i = 0; i < _examples.length; i++)
                PopupMenuItem(value: i, child: Text(_examples[i].$1)),
            ],
          ),
        ]),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: ListView(padding: const EdgeInsets.all(16), children: [
                SizedBox(
                  height: 40,
                  child: ListView(scrollDirection: Axis.horizontal, children: [
                    for (final s in _snippets)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ActionChip(
                            label: Text(s.$1),
                            shape: const StadiumBorder(),
                            backgroundColor: C.card,
                            onPressed: () => _insert(s.$2)),
                      ),
                  ]),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: code,
                  minLines: 14,
                  maxLines: null,
                  autocorrect: false,
                  enableSuggestions: false,
                  keyboardType: TextInputType.multiline,
                  style: const TextStyle(fontFamily: 'monospace', height: 1.4),
                  decoration: const InputDecoration(
                      hintText: 'Écris ton algorithme ici'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: inputs,
                  autocorrect: false,
                  decoration: const InputDecoration(
                      labelText: 'Entrées pour « Lire » (séparées par des espaces)'),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                    onPressed: _run,
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('Exécuter')),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  OutlinedButton.icon(
                      onPressed: _trace,
                      icon: const Icon(Icons.timeline),
                      label: const Text('Trace pas à pas')),
                  OutlinedButton.icon(
                      onPressed: _analyse,
                      icon: const Icon(Icons.speed),
                      label: const Text('Mesurer la complexité')),
                ]),
                const SizedBox(height: 16),
                if (result != null) _result(result!),
              ]),
            ),
          ),
        ),
      );
}
