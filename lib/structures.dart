import 'package:flutter/material.dart';

import 'theme.dart';

/// Démonstrations interactives : tableau, pile, file circulaire, liste chaînée.
class StructuresScreen extends StatefulWidget {
  const StructuresScreen({super.key});
  @override
  State<StructuresScreen> createState() => _StructuresScreenState();
}

class _StructuresScreenState extends State<StructuresScreen> {
  static const arrCap = 10, pileCap = 7, fileCap = 8;
  final value = TextEditingController();
  final pos = TextEditingController(text: '1');
  final msgs = ['', '', '', ''];
  final arr = <int>[10, 20, 30, 40, 50];
  final pile = <int>[];
  final file = List<int?>.filled(fileCap, null);
  int head = 0, tail = 0, count = 0;
  final list = <int>[];
  int? hl; // case ou nœud mis en évidence
  int tab = 0;

  @override
  void dispose() {
    value.dispose();
    pos.dispose();
    super.dispose();
  }

  void _say(String m, [int? h]) => setState(() {
        msgs[tab] = m;
        hl = h;
      });

  int? get _x {
    final v = int.tryParse(value.text.trim());
    if (v == null) _say('Entre un nombre entier dans « Valeur ».');
    return v;
  }

  int? get _p {
    final v = int.tryParse(pos.text.trim());
    if (v == null) _say('Entre un nombre entier dans « Position ».');
    return v;
  }

  // ----- tableau -----
  void _arrInsert() {
    final x = _x, p = _p;
    if (x == null || p == null) return;
    if (arr.length >= arrCap) return _say('Tableau plein ($arrCap cases).');
    if (p < 1 || p > arr.length + 1) {
      return _say('Position entre 1 et ${arr.length + 1}.');
    }
    final shifts = arr.length - (p - 1);
    setState(() => arr.insert(p - 1, x));
    _say(
        'Ajout de $x en position $p : $shifts décalage(s) vers la droite. '
        'Au début, il faut décaler tous les éléments : O(n). À la fin : aucun décalage, O(1).',
        p - 1);
  }

  void _arrDelete() {
    final p = _p;
    if (p == null) return;
    if (p < 1 || p > arr.length) return _say('Position entre 1 et ${arr.length}.');
    final shifts = arr.length - p;
    setState(() => arr.removeAt(p - 1));
    _say(
        'Suppression en position $p : $shifts décalage(s) vers la gauche. '
        'Supprimer le premier élément coûte O(n).');
  }

  void _arrRead() {
    final p = _p;
    if (p == null) return;
    if (p < 1 || p > arr.length) return _say('Position entre 1 et ${arr.length}.');
    _say('T[$p] = ${arr[p - 1]} : accès direct par l\'indice, O(1).', p - 1);
  }

  // ----- pile -----
  void _push() {
    final x = _x;
    if (x == null) return;
    if (pile.length == pileCap) {
      return _say('Débordement positif : la pile est pleine ($pileCap cases).');
    }
    setState(() => pile.add(x));
    _say('EMPILER(P, $x) : P.sommet ← P.sommet + 1 ; P[P.sommet] ← $x. '
        'Nombre d\'opérations constant : O(1).', pile.length - 1);
  }

  void _pop() {
    if (pile.isEmpty) {
      return _say('Débordement négatif : la pile est vide (PILE-VIDE renvoie VRAI).');
    }
    final x = pile.last;
    setState(() => pile.removeLast());
    _say('DÉPILER(P) : P.sommet ← P.sommet − 1, retourne $x. '
        'Dernier entré, premier sorti (LIFO). O(1).');
  }

  // ----- file -----
  void _enqueue() {
    final x = _x;
    if (x == null) return;
    if (count == fileCap) return _say('Débordement positif : la file est pleine.');
    final at = tail;
    setState(() {
      file[tail] = x;
      tail = (tail + 1) % fileCap;
      count++;
    });
    _say('ENFILER(F, $x) : F[queue] ← $x ; si queue = longueur alors queue ← 1 '
        'sinon queue ← queue + 1. La file est circulaire. O(1).', at);
  }

  void _dequeue() {
    if (count == 0) return _say('Débordement négatif : la file est vide.');
    final x = file[head];
    setState(() {
      file[head] = null;
      head = (head + 1) % fileCap;
      count--;
    });
    _say('DÉFILER(F) : retourne $x et avance la tête. '
        'Premier entré, premier sorti (FIFO). O(1).');
  }

  // ----- liste chaînée -----
  void _listInsert() {
    final x = _x;
    if (x == null) return;
    setState(() => list.insert(0, x));
    _say('INSERER-LISTE(L, x) : x.succ ← L.tête ; L.tête ← x. '
        'Insertion en tête : O(1), sans aucun décalage (contrairement au tableau).', 0);
  }

  void _listSearch() {
    final x = _x;
    if (x == null) return;
    final k = list.indexOf(x);
    if (k < 0) {
      return _say('RECHERCHE-LISTE : ${list.length} nœud(s) parcouru(s), '
          '$x absent → NIL. Recherche linéaire : O(n).');
    }
    _say('RECHERCHE-LISTE : $x trouvé après ${k + 1} nœud(s) parcouru(s). '
        'Au pire, tous les nœuds : O(n).', k);
  }

  void _listDelete() {
    final x = _x;
    if (x == null) return;
    final k = list.indexOf(x);
    if (k < 0) return _say('$x n\'est pas dans la liste.');
    setState(() => list.removeAt(k));
    _say('SUPPRIMER-LISTE : $x trouvé après ${k + 1} nœud(s), puis '
        'x.préd.succ ← x.succ. La suppression seule est O(1) si on a déjà le nœud ; '
        'avec la recherche : O(n).');
  }

  // ----- dessin -----
  Widget _box(String t, {bool on = false, bool filled = false, String? under}) =>
      Padding(
        padding: const EdgeInsets.all(4),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 52,
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: on ? C.amber : (filled ? C.container : C.card),
              border: Border.all(color: C.outline),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(t,
                style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: on ? C.onAmber : C.text)),
          ),
          SizedBox(
              height: 18,
              child: under == null
                  ? null
                  : Text(under, style: TextStyle(fontSize: 11, color: C.text2))),
        ]),
      );

  Widget _row(List<Widget> children) => SingleChildScrollView(
      scrollDirection: Axis.horizontal, child: Row(children: children));

  Widget _btn(String label, VoidCallback f) =>
      FilledButton(onPressed: f, child: Text(label));

  Widget _page(Widget drawing, List<Widget> buttons, String hint) =>
      ListView(padding: const EdgeInsets.all(16), children: [
        Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: drawing),
        Wrap(spacing: 8, runSpacing: 8, children: buttons),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
              color: C.card, borderRadius: BorderRadius.circular(16)),
          child: Text(msgs[tab].isEmpty ? hint : msgs[tab]),
        ),
      ]);

  Widget _tabArray() => _page(
      _row([
        for (var i = 0; i < arr.length; i++)
          _box('${arr[i]}', on: hl == i, under: '${i + 1}'),
        for (var i = arr.length; i < arrCap; i++) _box('', under: '${i + 1}'),
      ]),
      [
        _btn('Ajouter à la position', _arrInsert),
        _btn('Supprimer la position', _arrDelete),
        _btn('Lire la case', _arrRead),
      ],
      'Ajoute au début (position 1) puis à la fin : compare le nombre de décalages.');

  Widget _tabPile() => _page(
      Column(children: [
        for (var i = pileCap - 1; i >= 0; i--)
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            _box(i < pile.length ? '${pile[i]}' : '',
                on: hl == i, under: '${i + 1}'),
            SizedBox(
                width: 80,
                child: Text(i == pile.length - 1 ? '← sommet' : '',
                    style: TextStyle(color: C.primary))),
          ]),
      ]),
      [_btn('Empiler', _push), _btn('Dépiler', _pop)],
      'Empile des valeurs puis dépile : la dernière entrée sort la première.');

  Widget _tabFile() => _page(
      _row([
        for (var i = 0; i < fileCap; i++)
          _box(file[i] == null ? '' : '${file[i]}',
              on: hl == i,
              filled: file[i] != null,
              under: '${i + 1}'
                  '${i == head ? " tête" : ""}${i == tail ? " queue" : ""}'),
      ]),
      [_btn('Enfiler', _enqueue), _btn('Défiler', _dequeue)],
      'Enfile plusieurs valeurs, défile, puis enfile encore : la queue revient au début (file circulaire).');

  Widget _tabList() => _page(
      list.isEmpty
          ? Text('tête → NIL', style: TextStyle(color: C.text2))
          : _row([
              for (var i = 0; i < list.length; i++) ...[
                _box('${list[i]}', on: hl == i, under: i == 0 ? 'tête' : null),
                Icon(Icons.arrow_forward, color: C.text2, size: 18),
              ],
              Text('NIL', style: TextStyle(color: C.text2)),
            ]),
      [
        _btn('Insérer en tête', _listInsert),
        _btn('Rechercher', _listSearch),
        _btn('Supprimer la valeur', _listDelete),
      ],
      'Insère des valeurs en tête, puis cherche la plus ancienne : compte les nœuds parcourus.');

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 4,
        child: Builder(builder: (context) {
          final c = DefaultTabController.of(context);
          c.addListener(() {
            if (tab != c.index && !c.indexIsChanging) {
              setState(() {
                tab = c.index;
                hl = null;
              });
            }
          });
          return Scaffold(
            appBar: AppBar(
              title: const Text('Structures de données'),
              bottom: const TabBar(isScrollable: true, tabs: [
                Tab(text: 'Tableau'),
                Tab(text: 'Pile'),
                Tab(text: 'File'),
                Tab(text: 'Liste chaînée'),
              ]),
            ),
            body: SafeArea(
              child: Column(children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Row(children: [
                    Expanded(
                        child: TextField(
                            controller: value,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'Valeur'))),
                    if (tab == 0) ...[
                      const SizedBox(width: 12),
                      Expanded(
                          child: TextField(
                              controller: pos,
                              keyboardType: TextInputType.number,
                              decoration:
                                  const InputDecoration(labelText: 'Position'))),
                    ],
                  ]),
                ),
                Expanded(
                  child: TabBarView(children: [
                    _tabArray(),
                    _tabPile(),
                    _tabFile(),
                    _tabList(),
                  ]),
                ),
              ]),
            ),
          );
        }),
      );
}
