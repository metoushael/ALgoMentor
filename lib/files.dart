import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'editor.dart';
import 'theme.dart';

const allowedExt = {
  'pdf', 'md', 'txt', 'csv', 'algo', 'py', 'c', 'cpp', 'java', 'js', 'json', 'html',
};

bool isFileBlock(String lang) {
  final l = lang.toLowerCase();
  return l.startsWith('fichier:') || l.startsWith('file:');
}

/// Nom de fichier sûr : lettres, chiffres, espaces, « . _ - » et une extension connue.
String safeName(String raw) {
  var n = raw
      .trim()
      .replaceAll(RegExp(r'[^\p{L}\p{N} ._-]', unicode: true), '')
      .replaceAll(RegExp(r'\.{2,}'), '.')
      .trim();
  while (n.startsWith('.')) {
    n = n.substring(1).trim();
  }
  if (n.isEmpty) n = 'fichier';
  if (!n.contains('.')) n = '$n.txt';
  final dot = n.lastIndexOf('.');
  var base = n.substring(0, dot);
  var ext = n.substring(dot + 1).toLowerCase();
  if (!allowedExt.contains(ext)) ext = 'txt';
  if (base.length > 80) base = base.substring(0, 80);
  if (base.isEmpty) base = 'fichier';
  return '$base.$ext';
}

pw.Widget _rich(String s, pw.TextStyle style) {
  final parts = s.replaceAll('`', '').split('**');
  return pw.RichText(
    text: pw.TextSpan(style: style, children: [
      for (var i = 0; i < parts.length; i++)
        pw.TextSpan(
            text: parts[i],
            style: i.isOdd ? pw.TextStyle(fontWeight: pw.FontWeight.bold) : null),
    ]),
  );
}

/// Convertit un Markdown simple (titres, listes, tableaux, code) en PDF.
Future<Uint8List> buildPdf(String markdown) async {
  Future<pw.Font> font(String f) async =>
      pw.Font.ttf(await rootBundle.load('assets/fonts/$f'));
  final base = await font('DejaVuSans.ttf');
  final bold = await font('DejaVuSans-Bold.ttf');
  final mono = await font('DejaVuSansMono.ttf');
  final body = pw.TextStyle(fontSize: 11, lineSpacing: 3);
  final widgets = <pw.Widget>[];
  final lines = markdown.replaceAll('\r', '').split('\n');
  var i = 0;
  while (i < lines.length) {
    final line = lines[i];
    final t = line.trim();
    if (t.startsWith('```') || t.startsWith('~~~')) {
      i++;
      while (i < lines.length &&
          !lines[i].trim().startsWith('```') &&
          !lines[i].trim().startsWith('~~~')) {
        widgets.add(pw.Container(
          color: PdfColors.grey200,
          padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 1),
          child: pw.Text(lines[i].isEmpty ? ' ' : lines[i],
              style: pw.TextStyle(font: mono, fontSize: 9)),
        ));
        i++;
      }
      i++;
      widgets.add(pw.SizedBox(height: 8));
      continue;
    }
    if (t.startsWith('|')) {
      final rows = <List<String>>[];
      while (i < lines.length && lines[i].trim().startsWith('|')) {
        var r = lines[i].trim();
        r = r.substring(1);
        if (r.endsWith('|')) r = r.substring(0, r.length - 1);
        final cells = [
          for (final c in r.split('|')) c.trim().replaceAll('**', '').replaceAll('`', ''),
        ];
        if (!cells.every((c) => RegExp(r'^:?-+:?$').hasMatch(c))) rows.add(cells);
        i++;
      }
      final n = rows.fold<int>(0, (m, r) => r.length > m ? r.length : m);
      widgets.add(pw.Table(
        border: pw.TableBorder.all(color: PdfColors.grey600, width: 0.5),
        children: [
          for (var k = 0; k < rows.length; k++)
            pw.TableRow(
              decoration:
                  k == 0 ? const pw.BoxDecoration(color: PdfColors.grey300) : null,
              children: [
                for (var j = 0; j < n; j++)
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(4),
                    child: pw.Text(j < rows[k].length ? rows[k][j] : '',
                        style: pw.TextStyle(
                            fontSize: 10,
                            fontWeight:
                                k == 0 ? pw.FontWeight.bold : pw.FontWeight.normal)),
                  ),
              ],
            ),
        ],
      ));
      widgets.add(pw.SizedBox(height: 8));
      continue;
    }
    final h = RegExp(r'^(#{1,3})\s+(.*)$').firstMatch(t);
    if (h != null) {
      final size = [22.0, 17.0, 14.0][h.group(1)!.length - 1];
      widgets.add(pw.Padding(
        padding: const pw.EdgeInsets.only(top: 10, bottom: 4),
        child: pw.Text(h.group(2)!.replaceAll('**', ''),
            style: pw.TextStyle(fontSize: size, fontWeight: pw.FontWeight.bold)),
      ));
    } else if (RegExp(r'^[-*•]\s+').hasMatch(t)) {
      widgets.add(pw.Padding(
        padding: const pw.EdgeInsets.only(left: 12, top: 1),
        child: _rich('• ${t.replaceFirst(RegExp(r'^[-*•]\s+'), '')}', body),
      ));
    } else if (t.isEmpty) {
      widgets.add(pw.SizedBox(height: 6));
    } else {
      widgets.add(pw.Padding(
          padding: const pw.EdgeInsets.only(top: 1), child: _rich(t, body)));
    }
    i++;
  }
  final doc = pw.Document(title: 'AlgoMentor');
  doc.addPage(pw.MultiPage(
    pageTheme: pw.PageTheme(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(40),
      theme: pw.ThemeData.withFont(base: base, bold: bold),
    ),
    build: (_) => widgets.isEmpty ? [pw.Text('(vide)')] : widgets,
  ));
  return doc.save();
}

class FileCard extends StatelessWidget {
  const FileCard(
      {super.key, required this.lang, required this.content, required this.done});
  final String lang, content;
  final bool done;

  String get name => safeName(lang.substring(lang.indexOf(':') + 1));

  Future<void> _save(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final bytes = name.endsWith('.pdf')
          ? await buildPdf(content)
          : Uint8List.fromList(utf8.encode(content));
      final path = await FilePicker.platform.saveFile(
          dialogTitle: 'Enregistrer le fichier', fileName: name, bytes: bytes);
      final mobile = defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS;
      if (path != null && !mobile) await File(path).writeAsBytes(bytes);
      if (path != null) messenger.showSnackBar(const SnackBar(content: Text('Fichier enregistré.')));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Création impossible : $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAlgo = name.endsWith('.algo');
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: C.card,
          border: Border.all(color: C.outline),
          borderRadius: BorderRadius.circular(18)),
      child: !done
          ? Row(children: [
              const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2)),
              const SizedBox(width: 12),
              Text('Création de $name…'),
            ])
          : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(name.endsWith('.pdf')
                    ? Icons.picture_as_pdf_outlined
                    : Icons.description_outlined),
                const SizedBox(width: 10),
                Expanded(
                    child: Text(name,
                        style: const TextStyle(fontWeight: FontWeight.w600))),
              ]),
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 8, children: [
                FilledButton.icon(
                    onPressed: () => _save(context),
                    icon: const Icon(Icons.download),
                    label: const Text('Enregistrer')),
                OutlinedButton.icon(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: content));
                      ScaffoldMessenger.of(context)
                          .showSnackBar(const SnackBar(content: Text('Copié')));
                    },
                    icon: const Icon(Icons.copy),
                    label: const Text('Copier le texte')),
                if (isAlgo)
                  OutlinedButton.icon(
                      onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                              builder: (_) => EditorScreen(initial: content))),
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('Ouvrir dans l\'éditeur')),
              ]),
            ]),
    );
  }
}
