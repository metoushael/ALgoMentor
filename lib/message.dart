import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';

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
  const Answer(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final b in splitBlocks(text))
            if (b.code)
              _code(context, b.lang, b.text)
            else
              MarkdownBody(data: b.text, selectable: true),
        ],
      );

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

class Typing extends StatefulWidget {
  const Typing({super.key});
  @override
  State<Typing> createState() => _TypingState();
}

class _TypingState extends State<Typing> with SingleTickerProviderStateMixin {
  late final anim = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 900))
    ..repeat();

  @override
  void dispose() {
    anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: anim,
        builder: (_, __) => Row(mainAxisSize: MainAxisSize.min, children: [
          for (var i = 0; i < 3; i++)
            Transform.translate(
              offset: Offset(
                  0,
                  ((anim.value - i * 0.2) % 1) < 0.4 ? -5 : 0),
              child: Container(
                width: 8,
                height: 8,
                margin: const EdgeInsets.symmetric(horizontal: 3, vertical: 8),
                decoration: BoxDecoration(
                    color: C.primary, shape: BoxShape.circle),
              ),
            ),
        ]),
      );
}
