import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';

class Page {
  Page(this.src, this.page, this.text) : words = tokens(text);
  final String src;
  final int page;
  final String text;
  final List<String> words;
}

const _stop = {
  'les', 'des', 'une', 'est', 'que', 'qui', 'pour', 'dans', 'par', 'sur',
  'avec', 'moi', 'mon', 'comment', 'quoi', 'peux', 'fais', 'donne',
  'explique', 'cette', 'ces', 'son', 'aux', 'pas', 'plus',
};

List<String> tokens(String s) {
  const from = 'àâäéèêëîïôöùûüç';
  const to = 'aaaeeeeiioouuuc';
  var t = s.toLowerCase();
  for (var i = 0; i < from.length; i++) {
    t = t.replaceAll(from[i], to[i]);
  }
  return t
      .split(RegExp(r'[^a-z0-9]+'))
      .where((w) => w.length > 2 && !_stop.contains(w))
      .toList();
}

class Cours {
  Cours(this.pages);
  final List<Page> pages;

  static Future<Cours> load() async {
    final raw = await rootBundle.loadString('assets/cours.json');
    return Cours([
      for (final p in jsonDecode(raw) as List)
        Page(p['src'] as String, p['page'] as int, p['text'] as String),
    ]);
  }

  /// Pages d'un chapitre, de [from] à [to] (limitées en taille).
  String range(String src, int from, int to) {
    final text = pages
        .where((p) => p.src == src && p.page >= from && p.page <= to)
        .map((p) => '[${p.src}, p. ${p.page}]\n${p.text}')
        .join('\n\n');
    return text.length > 12000 ? text.substring(0, 12000) : text;
  }

  /// Les pages les plus proches de la question (score TF-IDF simple).
  String search(String query, {int limit = 10}) {
    final q = tokens(query).toSet();
    final idf = <String, double>{
      for (final w in q)
        w: log((pages.length + 1) /
            (1 + pages.where((p) => p.words.contains(w)).length)),
    };
    final scored = <(double, Page)>[];
    for (final p in pages) {
      var score = 0.0;
      for (final w in q) {
        final n = p.words.where((x) => x == w).length;
        if (n > 0) score += (1 + log(n)) * idf[w]!;
      }
      if (score > 0) scored.add((score, p));
    }
    scored.sort((a, b) => b.$1.compareTo(a.$1));
    return scored
        .take(limit)
        .map((e) => '[${e.$2.src}, p. ${e.$2.page}]\n${e.$2.text}')
        .join('\n\n');
  }
}
