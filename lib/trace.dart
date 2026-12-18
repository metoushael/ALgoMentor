import 'dart:async';

import 'package:flutter/material.dart';

import 'interp.dart' as ip;
import 'theme.dart';

class TraceScreen extends StatefulWidget {
  const TraceScreen({super.key, required this.code, required this.result});
  final String code;
  final ip.RunResult result;
  @override
  State<TraceScreen> createState() => _TraceScreenState();
}

class _TraceScreenState extends State<TraceScreen> {
  int i = 0;
  Timer? timer;

  List<ip.TraceRow> get rows => widget.result.trace;
  List<String> get lines => widget.code.split('\n');

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  void _go(int to) => setState(() => i = to.clamp(0, rows.length - 1).toInt());

  void _play() {
    if (timer != null) {
      timer!.cancel();
      setState(() => timer = null);
      return;
    }
    if (i >= rows.length - 1) i = 0;
    timer = Timer.periodic(const Duration(milliseconds: 700), (t) {
      if (i >= rows.length - 1) {
        t.cancel();
        if (mounted) setState(() => timer = null);
      } else if (mounted) {
        setState(() => i++);
      }
    });
    setState(() {});
  }

  bool _changed(int k, String name) {
    if (k == 0) return true;
    final prev = rows[k - 1];
    if (prev.depth != rows[k].depth) return false;
    return prev.vars[name] != rows[k].vars[name];
  }

  Widget _step() {
    final row = rows[i];
    final ls = lines;
    final cur = row.line - 1;
    final from = (cur - 4).clamp(0, ls.length).toInt();
    final to = (cur + 6).clamp(0, ls.length).toInt();
    return ListView(padding: const EdgeInsets.all(16), children: [
      Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
            color: const Color(0xFF1F1B14),
            borderRadius: BorderRadius.circular(14)),
        child: Column(children: [
          for (var k = from; k < to; k++)
            Container(
              color: k == cur ? C.amber.withValues(alpha: 0.35) : null,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
              child: Row(children: [
                SizedBox(
                    width: 28,
                    child: Text('${k + 1}',
                        style: const TextStyle(color: Color(0xFF9A8F7C)))),
                Expanded(
                  child: Text(ls[k],
                      style: const TextStyle(
                          fontFamily: 'monospace', color: Colors.white)),
                ),
              ]),
            ),
        ]),
      ),
      const SizedBox(height: 12),
      Text(
          'Étape ${i + 1} / ${rows.length} · après la ligne ${row.line}'
          '${row.depth > 0 ? " (dans une fonction)" : ""}',
          style: const TextStyle(fontWeight: FontWeight.w600)),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final e in row.vars.entries)
          Chip(
            backgroundColor: _changed(i, e.key) ? C.amber : C.card,
            label: Text('${e.key} = ${e.value}',
                style: TextStyle(
                    color: _changed(i, e.key) ? C.onAmber : C.text)),
          ),
      ]),
      const SizedBox(height: 8),
      Text('En jaune : valeurs modifiées par cette instruction.',
          style: TextStyle(color: C.text2, fontSize: 13)),
      const SizedBox(height: 16),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        IconButton(
            tooltip: 'Début',
            onPressed: () => _go(0),
            icon: const Icon(Icons.first_page)),
        IconButton(
            tooltip: 'Précédent',
            onPressed: () => _go(i - 1),
            icon: const Icon(Icons.chevron_left)),
        IconButton.filled(
            tooltip: timer == null ? 'Lecture' : 'Pause',
            onPressed: _play,
            icon: Icon(timer == null ? Icons.play_arrow : Icons.pause)),
        IconButton(
            tooltip: 'Suivant',
            onPressed: () => _go(i + 1),
            icon: const Icon(Icons.chevron_right)),
        IconButton(
            tooltip: 'Fin',
            onPressed: () => _go(rows.length - 1),
            icon: const Icon(Icons.last_page)),
      ]),
      Slider(
          value: i.toDouble(),
          min: 0,
          max: (rows.length - 1).toDouble().clamp(1, double.infinity),
          divisions: rows.length > 1 ? rows.length - 1 : null,
          onChanged: (v) => _go(v.round())),
    ]);
  }

  Widget _table() {
    final shown = rows.length > 300 ? rows.sublist(0, 300) : rows;
    final names = <String>[];
    for (final r in shown) {
      for (final k in r.vars.keys) {
        if (!names.contains(k) && names.length < 12) names.add(k);
      }
    }
    return ListView(padding: const EdgeInsets.all(16), children: [
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          columns: [
            const DataColumn(label: Text('Étape')),
            const DataColumn(label: Text('Ligne')),
            for (final n in names) DataColumn(label: Text(n)),
          ],
          rows: [
            for (var k = 0; k < shown.length; k++)
              DataRow(cells: [
                DataCell(Text('${k + 1}')),
                DataCell(Text('${shown[k].line}')),
                for (final n in names)
                  DataCell(Text(shown[k].vars[n] ?? '',
                      style: TextStyle(
                          fontWeight: _changed(k, n)
                              ? FontWeight.w700
                              : FontWeight.w400,
                          color: _changed(k, n) ? C.primary : C.text))),
              ]),
          ],
        ),
      ),
      if (rows.length > shown.length)
        const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text('Seules les 300 premières étapes sont affichées.')),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.result;
    return Scaffold(
      appBar: AppBar(title: const Text('Trace d\'exécution')),
      body: rows.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(r.error != null
                    ? 'Rien à tracer : ${r.error}'
                    : 'Aucune instruction à tracer.'),
              ),
            )
          : DefaultTabController(
              length: 2,
              child: Column(children: [
                if (r.error != null)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                        color: C.errorBox,
                        borderRadius: BorderRadius.circular(14)),
                    child: Text(
                        'L\'exécution s\'est arrêtée${r.errorLine != null ? " ligne ${r.errorLine}" : ""} : ${r.error}'),
                  ),
                const TabBar(tabs: [
                  Tab(text: 'Pas à pas'),
                  Tab(text: 'Tableau de trace'),
                ]),
                Expanded(
                    child: TabBarView(children: [_step(), _table()])),
              ]),
            ),
    );
  }
}
