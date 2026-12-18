import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';

import 'files.dart';
import 'theme.dart';

/// Découpe une réponse en texte et blocs de code (même non terminés).
List<({bool code, String lang, String text})> splitBlocks(String source) {
  final out = <({bool code, String lang, String text})>[];
  final buffer = <String>[];
  var code = false;
  var lang = '';
  void flush() {
    final text = buffer.join('\n');
    if (text.trim().isNotEmpty) {
      out.add((code: code, lang: lang, text: text));
    }
    buffer.clear();
  }

  for (final line in source.split('\n')) {
    if (line.trimLeft().startsWith('```')) {
      flush();
      code = !code;
      lang = code ? line.trim().substring(3).trim() : '';
    } else {
      buffer.add(line);
    }
  }
  flush();
  return out;
}

/// Sépare les tableaux Markdown du reste du texte.
List<({bool table, String text})> splitTables(String src) {
  final out = <({bool table, String text})>[];
  final buf = <String>[];
  var table = false;
  void flush() {
    final t = buf.join('\n');
    if (t.trim().isNotEmpty) out.add((table: table, text: t));
    buf.clear();
  }

  for (final line in src.split('\n')) {
    final row = line.trim().startsWith('|');
    if (row != table) {
      flush();
      table = row;
    }
    buf.add(line);
  }
  flush();
  return out;
}

/// Texte sans symboles Markdown pour la lecture à voix haute.
String speakable(String source) => splitBlocks(source)
    .map((b) => b.code ? 'Voir le code à l\'écran.' : b.text)
    .join('\n')
    .replaceAll(RegExp(r'[*_#`|>]'), ' ')
    .replaceAll(RegExp(r'-{3,}'), ' ');

void copy(BuildContext context, String text) {
  Clipboard.setData(ClipboardData(text: text));
  ScaffoldMessenger.of(context)
      .showSnackBar(const SnackBar(content: Text('Copié')));
}

class Answer extends StatelessWidget {
  const Answer(this.text, {super.key, this.done = true});
  final String text;
  final bool done;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final b in splitBlocks(text))
            if (b.code && isFileBlock(b.lang))
              FileCard(lang: b.lang, content: b.text, done: done)
            else if (b.code)
              _code(context, b.lang, b.text)
            else
              for (final s in splitTables(b.text))
                if (s.table)
                  _table(s.text)
                else
                  MarkdownBody(data: s.text, selectable: true),
        ],
      );

  Widget _table(String text) {
    final rows = <List<String>>[];
    for (final line in text.split('\n')) {
      var t = line.trim();
      if (t.startsWith('|')) t = t.substring(1);
      if (t.endsWith('|')) t = t.substring(0, t.length - 1);
      final cells = [
        for (final c in t.split('|'))
          c.trim().replaceAll('**', '').replaceAll('`', ''),
      ];
      if (cells.every((c) => RegExp(r'^:?-+:?$').hasMatch(c))) continue;
      rows.add(cells);
    }
    if (rows.isEmpty) return const SizedBox();
    final n = rows.fold<int>(0, (m, r) => r.length > m ? r.length : m);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Table(
          defaultColumnWidth: const IntrinsicColumnWidth(),
          border: TableBorder.all(
              color: C.outline, borderRadius: BorderRadius.circular(8)),
          children: [
            for (var i = 0; i < rows.length; i++)
              TableRow(
                decoration:
                    i == 0 ? BoxDecoration(color: C.container) : null,
                children: [
                  for (var j = 0; j < n; j++)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 320),
                        child: SelectableText(
                            j < rows[i].length ? rows[i][j] : '',
                            style: TextStyle(
                                fontWeight: i == 0
                                    ? FontWeight.w700
                                    : FontWeight.w400)),
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _code(BuildContext context, String lang, String code) => Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
            color: const Color(0xFF1F1B14),
            borderRadius: BorderRadius.circular(14)),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            const SizedBox(width: 16),
            Expanded(
                child: Text(lang.isEmpty ? 'algorithme' : lang,
                    style: const TextStyle(
                        color: Color(0xFFD4C4AE), fontSize: 12))),
            TextButton.icon(
              onPressed: () => copy(context, code),
              icon: const Icon(Icons.copy, size: 16, color: Color(0xFFD4C4AE)),
              label: const Text('Copier',
                  style: TextStyle(color: Color(0xFFD4C4AE))),
            ),
          ]),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: SelectableText(code,
                style: const TextStyle(
                    fontFamily: 'monospace',
                    color: Colors.white,
                    height: 1.5)),
          ),
        ]),
      );
}

/// Indicateur sobre : étincelle qui tourne et texte qui brille.
class Typing extends StatefulWidget {
  const Typing({super.key});
  @override
  State<Typing> createState() => _TypingState();
}

class _TypingState extends State<Typing> with SingleTickerProviderStateMixin {
  static const phrases = [
    'Réflexion…',
    'Recherche dans ton cours…',
    'Rédaction de la réponse…',
  ];
  late final anim = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1600))
    ..repeat();
  late final Timer timer = Timer.periodic(const Duration(seconds: 4), (_) {
    if (mounted) setState(() => step++);
  });
  int step = 0;

  @override
  void initState() {
    super.initState();
    timer; // démarre le minuteur
  }

  @override
  void dispose() {
    timer.cancel();
    anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: anim,
        builder: (_, __) {
          final v = anim.value * 1.6 - 0.3;
          double clamp(double x) => x < 0 ? 0 : (x > 1 ? 1 : x);
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Transform.rotate(
                angle: anim.value * 6.2832,
                child: Icon(Icons.auto_awesome, size: 18, color: C.primary),
              ),
              const SizedBox(width: 10),
              ShaderMask(
                blendMode: BlendMode.srcIn,
                shaderCallback: (r) => LinearGradient(
                  colors: [
                    C.text2.withValues(alpha: 0.35),
                    C.text,
                    C.text2.withValues(alpha: 0.35),
                  ],
                  stops: [clamp(v - 0.3), clamp(v), clamp(v + 0.3)],
                ).createShader(r),
                child: Text(phrases[step % phrases.length],
                    style: const TextStyle(fontSize: 15)),
              ),
            ]),
          );
        },
      );
}
