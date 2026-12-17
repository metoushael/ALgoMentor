import 'dart:math' as math;

// Interpréteur du pseudo-code du cours. Sans dépendance à Flutter.

class AlgoError implements Exception {
  AlgoError(this.message, [this.line]);
  final String message;
  final int? line;
  @override
  String toString() => message;
}

const _from = 'àâäéèêëîïôöùûüç';
const _to = 'aaaeeeeiioouuuc';

/// Minuscules sans accents : sert à reconnaître les mots-clés.
String norm(String s) {
  final b = StringBuffer();
  for (final r in s.toLowerCase().runes) {
    final ch = String.fromCharCode(r);
    final i = _from.indexOf(ch);
    b.write(i >= 0 ? _to[i] : ch);
  }
  return b.toString();
}

enum TK { num, str, id, op, eof }

class Tok {
  Tok(this.k, this.text, this.line, [this.value]);
  final TK k;
  final String text;
  final int line;
  final Object? value;
  String get low => norm(text);
}

bool _isLetter(String c) {
  final u = c.codeUnitAt(0);
  return (u >= 65 && u <= 90) ||
      (u >= 97 && u <= 122) ||
      u == 95 ||
      (u >= 0xC0 && u <= 0xFF);
}

bool _isDigit(String c) {
  final u = c.codeUnitAt(0);
  return u >= 48 && u <= 57;
}

List<Tok> tokenize(String src) {
  final out = <Tok>[];
  var i = 0;
  var line = 1;
  final n = src.length;
  const two = {
    '<-': '<-',
    '<=': '<=',
    '>=': '>=',
    '<>': '<>',
    '!=': '<>',
    '==': '=',
    ':=': '<-',
    '&&': '&&',
    '||': '||',
  };
  const uni = {'←': '<-', '≤': '<=', '≥': '>=', '≠': '<>'};
  while (i < n) {
    final c = src[i];
    if (c == '\n') {
      line++;
      i++;
      continue;
    }
    if (c == ' ' || c == '\t' || c == '\r') {
      i++;
      continue;
    }
    if (c == '/' && i + 1 < n && src[i + 1] == '/') {
      while (i < n && src[i] != '\n') {
        i++;
      }
      continue;
    }
    if (c == '"' || c == '“' || c == '«') {
      var j = i + 1;
      final b = StringBuffer();
      while (j < n && src[j] != '"' && src[j] != '”' && src[j] != '»') {
        if (src[j] == '\n') break;
        b.write(src[j]);
        j++;
      }
      if (j >= n || src[j] == '\n') {
        throw AlgoError('Texte non fermé : il manque un guillemet.', line);
      }
      out.add(Tok(TK.str, b.toString(), line, b.toString()));
      i = j + 1;
      continue;
    }
    if (_isDigit(c)) {
      var j = i;
      while (j < n && _isDigit(src[j])) {
        j++;
      }
      if (j + 1 < n && src[j] == '.' && _isDigit(src[j + 1])) {
        j++;
        while (j < n && _isDigit(src[j])) {
          j++;
        }
      }
      final text = src.substring(i, j);
      out.add(Tok(TK.num, text, line, num.parse(text)));
      i = j;
      continue;
    }
    if (_isLetter(c)) {
      var j = i;
      while (j < n) {
        final d = src[j];
        if (_isLetter(d) || _isDigit(d)) {
          j++;
        } else if ((d == "'" || d == '’') && j + 1 < n && _isLetter(src[j + 1])) {
          j++;
        } else {
          break;
        }
      }
      out.add(Tok(TK.id, src.substring(i, j).replaceAll('’', "'"), line));
      i = j;
      continue;
    }
    if (uni.containsKey(c)) {
      out.add(Tok(TK.op, uni[c]!, line));
      i++;
      continue;
    }
    if (i + 1 < n && two.containsKey(src.substring(i, i + 2))) {
      out.add(Tok(TK.op, two[src.substring(i, i + 2)]!, line));
      i += 2;
      continue;
    }
    if ('+-*/%()[],:;.=<>^!'.contains(c)) {
      out.add(Tok(TK.op, c, line));
      i++;
      continue;
    }
    throw AlgoError('Caractère inattendu : « $c ».', line);
  }
  out.add(Tok(TK.eof, '', line));
  return out;
}

// ---------- arbre syntaxique ----------

abstract class Expr {
  Expr(this.line);
  final int line;
}

class Num extends Expr {
  Num(this.v, super.line);
  final num v;
}

class Str extends Expr {
  Str(this.v, super.line);
  final String v;
}

class Bool extends Expr {
  Bool(this.v, super.line);
  final bool v;
}

class Var extends Expr {
  Var(this.name, super.line);
  final String name;
}

class ListLit extends Expr {
  ListLit(this.items, super.line);
  final List<Expr> items;
}

class Un extends Expr {
  Un(this.op, this.e, super.line);
  final String op;
  final Expr e;
}

class Bin extends Expr {
  Bin(this.op, this.l, this.r, super.line);
  final String op;
  final Expr l, r;
}

class Apply extends Expr {
  Apply(this.name, this.groups, this.kinds, super.line);
  final String name;
  final List<List<Expr>> groups;
  final List<String> kinds;
}

class LV {
  LV(this.name, this.groups, this.kinds, this.line);
  final String name;
  final List<List<Expr>> groups;
  final List<String> kinds;
  final int line;
}

abstract class Stmt {
  Stmt(this.line);
  final int line;
}

class Assign extends Stmt {
  Assign(this.target, this.e, super.line);
  final LV target;
  final Expr e;
}

class Write extends Stmt {
  Write(this.args, super.line);
  final List<Expr> args;
}

class Read extends Stmt {
  Read(this.targets, super.line);
  final List<LV> targets;
}

class For extends Stmt {
  For(this.name, this.from, this.to, this.step, this.body, super.line);
  final String name;
  final Expr from, to;
  final Expr? step;
  final List<Stmt> body;
}

class While extends Stmt {
  While(this.cond, this.body, super.line);
  final Expr cond;
  final List<Stmt> body;
}

class Repeat extends Stmt {
  Repeat(this.body, this.cond, super.line);
  final List<Stmt> body;
  final Expr cond;
}

class If extends Stmt {
  If(this.cond, this.then, this.els, super.line);
  final Expr cond;
  final List<Stmt> then;
  final List<Stmt>? els;
}

class Ret extends Stmt {
  Ret(this.e, super.line);
  final Expr? e;
}

class CallStmt extends Stmt {
  CallStmt(this.call, super.line);
  final Apply call;
}

class Block extends Stmt {
  Block(this.body, super.line);
  final List<Stmt> body;
}

class FuncDef {
  FuncDef(this.name, this.params, this.body);
  final String name;
  final List<String> params;
  final List<Stmt> body;
}

class Program {
  Program(this.funcs, this.main);
  final Map<String, FuncDef> funcs;
  final List<Stmt> main;
}

// ---------- analyse ----------

const _reserved = {
  'fin', 'faire', 'alors', 'sinon', 'debut', 'pas', "jusqu'a", 'jusqua',
};

class Parser {
  Parser(this.t);
  final List<Tok> t;
  int p = 0;

  Tok get cur => t[p];
  bool isId(String w) => cur.k == TK.id && cur.low == w;
  bool isOp(String s) => cur.k == TK.op && cur.text == s;
  bool get isUntil => isId("jusqu'a") || isId('jusqua');
  Tok next() {
    final x = t[p];
    if (x.k != TK.eof) p++;
    return x;
  }

  String describe(Tok x) =>
      x.k == TK.eof ? 'la fin du programme' : '« ${x.text} »';

  Never fail(String m, [Tok? at]) => throw AlgoError(m, (at ?? cur).line);

  bool acceptOp(String s) {
    if (isOp(s)) {
      p++;
      return true;
    }
    return false;
  }

  bool acceptId(String w) {
    if (isId(w)) {
      p++;
      return true;
    }
    return false;
  }

  void expectOp(String s) {
    if (!acceptOp(s)) fail('« $s » attendu, mais on trouve ${describe(cur)}.');
  }

  void expectId(String w, String shown) {
    if (!acceptId(w)) fail('« $shown » attendu, mais on trouve ${describe(cur)}.');
  }

  /// « Fin » suivi d'un mot facultatif écrit sur la même ligne.
  void expectEnd(List<String> optional) {
    final fin = cur;
    if (!acceptId('fin')) {
      fail('« Fin » attendu, mais on trouve ${describe(cur)}.');
    }
    for (final w in optional) {
      if (cur.line == fin.line && isId(w)) p++;
    }
  }

  void skipVars() {
    if (acceptId('variables')) {
      while (cur.k != TK.eof && !isId('debut')) {
        p++;
      }
    }
  }

  Program parseProgram() {
    final funcs = <String, FuncDef>{};
    final main = <Stmt>[];
    while (cur.k != TK.eof) {
      if (isId('fonction') || isId('procedure')) {
        final f = parseFunc();
        funcs[norm(f.name)] = f;
      } else if (isId('algorithme')) {
        p++;
        while (cur.k != TK.eof && !isId('variables') && !isId('debut')) {
          p++;
        }
        skipVars();
        expectId('debut', 'Début');
        main.addAll(parseStmts());
        expectEnd([]);
      } else if (isId('variables')) {
        skipVars();
      } else if (isId('fin') || isId('sinon') || isUntil) {
        fail('« ${cur.text} » ne correspond à aucun bloc ouvert.');
      } else {
        main.add(parseStmt());
      }
    }
    return Program(funcs, main);
  }

  FuncDef parseFunc() {
    p++;
    if (cur.k != TK.id) fail('Il manque le nom de la fonction.');
    final name = next().text;
    final params = <String>[];
    if (acceptOp('(')) {
      while (!isOp(')')) {
        if (cur.k == TK.eof) fail('Parenthèse « ) » manquante.');
        if (cur.k == TK.id) {
          params.add(cur.text);
          p++;
        } else if (isOp(',') || isOp(';')) {
          p++;
        } else if (isOp(':')) {
          p++;
          var d = 0;
          while (cur.k != TK.eof &&
              !(d == 0 && (isOp(',') || isOp(';') || isOp(')')))) {
            if (isOp('[') || isOp('(')) d++;
            if (isOp(']') || isOp(')')) d--;
            p++;
          }
          if (isOp(';') || isOp(',')) p++;
        } else {
          fail('Paramètre inattendu : ${describe(cur)}.');
        }
      }
      p++;
    }
    if (acceptOp(':')) {
      while (cur.k == TK.id && !isId('debut') && !isId('variables')) {
        p++;
      }
    }
    skipVars();
    expectId('debut', 'Début');
    final body = parseStmts();
    expectEnd(['fonction', 'procedure']);
    return FuncDef(name, params, body);
  }

  List<Stmt> parseStmts() {
    final out = <Stmt>[];
    while (cur.k != TK.eof && !isId('fin') && !isId('sinon') && !isUntil) {
      out.add(parseStmt());
    }
    return out;
  }

  List<Expr> parseList(String close) {
    final args = <Expr>[];
    if (!isOp(close)) {
      do {
        args.add(parseExpr());
      } while (acceptOp(','));
    }
    expectOp(close);
    return args;
  }

  Stmt parseStmt() {
    final tk = cur;
    final w = tk.k == TK.id ? tk.low : '';
    switch (w) {
      case 'ecrire':
      case 'afficher':
        p++;
        if (acceptOp('(')) return Write(parseList(')'), tk.line);
        final args = <Expr>[parseExpr()];
        while (acceptOp(',')) {
          args.add(parseExpr());
        }
        return Write(args, tk.line);
      case 'lire':
        p++;
        final paren = acceptOp('(');
        final targets = <LV>[parseLV()];
        while (acceptOp(',')) {
          targets.add(parseLV());
        }
        if (paren) expectOp(')');
        return Read(targets, tk.line);
      case 'pour':
        p++;
        if (cur.k != TK.id) fail('Il manque le nom de la variable après « Pour ».');
        final name = next().text;
        if (!acceptOp('<-')) fail('« ← » attendu après « Pour $name ».');
        final from = parseExpr();
        if (!(cur.k == TK.id && cur.low == 'a')) {
          fail('« à » attendu, mais on trouve ${describe(cur)}.');
        }
        p++;
        final to = parseExpr();
        Expr? step;
        if (acceptId('pas')) step = parseExpr();
        expectId('faire', 'Faire');
        final body = parseStmts();
        expectEnd(['pour']);
        return For(name, from, to, step, body, tk.line);
      case 'tant':
      case 'tantque':
        p++;
        if (w == 'tant') acceptId('que');
        final cond = parseExpr();
        expectId('faire', 'Faire');
        final body = parseStmts();
        expectEnd(['tant', 'tantque', 'que']);
        return While(cond, body, tk.line);
      case 'repeter':
        p++;
        final body = parseStmts();
        if (!isUntil) fail('« Jusqu\'à » attendu pour finir « Répéter ».');
        p++;
        return Repeat(body, parseExpr(), tk.line);
      case 'si':
        p++;
        final cond = parseExpr();
        expectId('alors', 'Alors');
        final then = parseStmts();
        List<Stmt>? els;
        if (acceptId('sinon')) els = parseStmts();
        expectEnd(['si']);
        return If(cond, then, els, tk.line);
      case 'retourne':
      case 'retourner':
      case 'retour':
      case 'renvoyer':
      case 'renvoie':
        p++;
        final none = cur.k == TK.eof ||
            isId('fin') ||
            isId('sinon') ||
            cur.line != tk.line;
        return Ret(none ? null : parseExpr(), tk.line);
      case 'debut':
        p++;
        final body = parseStmts();
        expectEnd([]);
        return Block(body, tk.line);
    }
    if (tk.k != TK.id || _reserved.contains(w)) {
      fail('Instruction non reconnue : ${describe(tk)}.');
    }
    final lv = parseLV();
    if (acceptOp('<-')) return Assign(lv, parseExpr(), tk.line);
    if (lv.groups.length == 1 && lv.kinds[0] == '(') {
      return CallStmt(Apply(lv.name, lv.groups, lv.kinds, tk.line), tk.line);
    }
    fail('« ← » attendu après « ${lv.name} ».', tk);
  }

  LV parseLV() {
    if (cur.k != TK.id) fail('Nom de variable attendu, mais on trouve ${describe(cur)}.');
    final nt = next();
    final groups = <List<Expr>>[];
    final kinds = <String>[];
    while (isOp('(') || isOp('[')) {
      final open = next().text;
      groups.add(parseList(open == '(' ? ')' : ']'));
      kinds.add(open);
    }
    return LV(nt.text, groups, kinds, nt.line);
  }

  Expr parseExpr() => parseOr();

  Expr parseOr() {
    var l = parseAnd();
    while (isId('ou') || isOp('||')) {
      final line = next().line;
      l = Bin('ou', l, parseAnd(), line);
    }
    return l;
  }

  Expr parseAnd() {
    var l = parseNot();
    while (isId('et') || isOp('&&')) {
      final line = next().line;
      l = Bin('et', l, parseNot(), line);
    }
    return l;
  }

  Expr parseNot() {
    if (isId('non') || isOp('!')) {
      final line = next().line;
      return Un('non', parseNot(), line);
    }
    return parseCmp();
  }

  Expr parseCmp() {
    var l = parseAdd();
    const ops = {'=', '<>', '<', '>', '<=', '>='};
    while (cur.k == TK.op && ops.contains(cur.text)) {
      final o = next();
      l = Bin(o.text, l, parseAdd(), o.line);
    }
    return l;
  }

  Expr parseAdd() {
    var l = parseMul();
    while (isOp('+') || isOp('-')) {
      final o = next();
      l = Bin(o.text, l, parseMul(), o.line);
    }
    return l;
  }

  Expr parseMul() {
    var l = parseUnary();
    while (isOp('*') || isOp('/') || isOp('%') || isId('div') || isId('mod')) {
      final o = next();
      final op = o.k == TK.id ? o.low : (o.text == '%' ? 'mod' : o.text);
      l = Bin(op, l, parseUnary(), o.line);
    }
    return l;
  }

  Expr parseUnary() {
    if (isOp('-') || isOp('+')) {
      final o = next();
      final e = parseUnary();
      return o.text == '-' ? Un('-', e, o.line) : e;
    }
    final base = parsePrimary();
    if (isOp('^')) {
      final o = next();
      return Bin('^', base, parseUnary(), o.line);
    }
    return base;
  }

  Expr parsePrimary() {
    final tk = cur;
    switch (tk.k) {
      case TK.num:
        p++;
        return Num(tk.value as num, tk.line);
      case TK.str:
        p++;
        return Str(tk.value as String, tk.line);
      case TK.id:
        if (_reserved.contains(tk.low)) {
          fail('Une valeur est attendue, mais on trouve ${describe(tk)}.');
        }
        if (tk.low == 'vrai') {
          p++;
          return Bool(true, tk.line);
        }
        if (tk.low == 'faux') {
          p++;
          return Bool(false, tk.line);
        }
        p++;
        final groups = <List<Expr>>[];
        final kinds = <String>[];
        while (isOp('(') || isOp('[')) {
          final open = next().text;
          groups.add(parseList(open == '(' ? ')' : ']'));
          kinds.add(open);
        }
        if (groups.isEmpty) return Var(tk.text, tk.line);
        return Apply(tk.text, groups, kinds, tk.line);
      case TK.op:
        if (tk.text == '(') {
          p++;
          final e = parseExpr();
          expectOp(')');
          return e;
        }
        if (tk.text == '[') {
          p++;
          return ListLit(parseList(']'), tk.line);
        }
      case TK.eof:
        break;
    }
    fail('Une valeur est attendue, mais on trouve ${describe(tk)}.');
  }
}

// ---------- exécution ----------

class TraceRow {
  TraceRow(this.line, this.vars, this.depth);
  final int line, depth;
  final Map<String, String> vars;
}

class RunResult {
  RunResult(this.output, this.error, this.errorLine, this.ops, this.steps,
      this.trace, this.truncated);
  final List<String> output;
  final String? error;
  final int? errorLine;
  final int ops, steps;
  final List<TraceRow> trace;
  final bool truncated;
}

class _Return implements Exception {
  _Return(this.value);
  final Object? value;
}

final _none = Object();

String fmt(Object? v) {
  if (v == null) return '(vide)';
  if (v is bool) return v ? 'Vrai' : 'Faux';
  if (v is int) return '$v';
  if (v is double) {
    if (v.isNaN || v.isInfinite) return '$v';
    if (v == v.roundToDouble() && v.abs() < 1e15) return v.round().toString();
    return double.parse(v.toStringAsFixed(10)).toString();
  }
  if (v is List) return '[${v.map(fmt).join(', ')}]';
  return '$v';
}

class Interpreter {
  Interpreter(this.prog,
      {this.inputs = const [], this.trace = false, this.maxSteps = 300000});
  final Program prog;
  final List<String> inputs;
  final bool trace;
  final int maxSteps;
  int _in = 0;
  int ops = 0, steps = 0;
  bool truncated = false;
  final out = <String>[];
  final rows = <TraceRow>[];
  final frames = <Map<String, Object?>>[{}];

  RunResult run() {
    String? err;
    int? line;
    try {
      _list(prog.main);
    } on AlgoError catch (e) {
      err = e.message;
      line = e.line;
    } on _Return {
      // « Retourne » au niveau principal : on s'arrête.
    } catch (e) {
      err = 'Erreur interne : $e';
    }
    return RunResult(out, err, line, ops, steps, rows, truncated);
  }

  void _tick(int line) {
    if (++steps > maxSteps) {
      throw AlgoError('Trop d\'étapes : boucle infinie ?', line);
    }
  }

  void _list(List<Stmt> l) {
    for (final s in l) {
      _exec(s);
    }
  }

  void _emit(String s) {
    if (out.length >= 2000) {
      truncated = true;
      return;
    }
    out.add(s);
  }

  void _snap(int line) {
    if (!trace) return;
    if (rows.length >= 3000) {
      truncated = true;
      return;
    }
    rows.add(TraceRow(line,
        {for (final e in frames.last.entries) e.key: fmt(e.value)},
        frames.length - 1));
  }

  void _exec(Stmt s) {
    _tick(s.line);
    if (s is Assign) {
      final v = _eval(s.e);
      ops++;
      _assign(s.target, v, s.e is Var);
      _snap(s.line);
    } else if (s is Write) {
      final b = StringBuffer();
      for (final e in s.args) {
        b.write(fmt(_eval(e)));
      }
      ops++;
      _emit(b.toString());
      _snap(s.line);
    } else if (s is Read) {
      for (final lv in s.targets) {
        ops++;
        _assign(lv, _readValue(s.line), false);
      }
      _snap(s.line);
    } else if (s is If) {
      if (_cond(s.cond)) {
        _list(s.then);
      } else if (s.els != null) {
        _list(s.els!);
      }
    } else if (s is While) {
      while (_cond(s.cond)) {
        _list(s.body);
        _tick(s.line);
      }
    } else if (s is Repeat) {
      do {
        _list(s.body);
        _tick(s.line);
      } while (!_cond(s.cond));
    } else if (s is For) {
      _for(s);
    } else if (s is Ret) {
      throw _Return(s.e == null ? null : _eval(s.e!));
    } else if (s is CallStmt) {
      _eval(s.call);
      _snap(s.line);
    } else if (s is Block) {
      _list(s.body);
    }
  }

  bool _refs(Expr e, String name) {
    if (e is Var) return e.name == name;
    if (e is Bin) return _refs(e.l, name) || _refs(e.r, name);
    if (e is Un) return _refs(e.e, name);
    if (e is ListLit) return e.items.any((x) => _refs(x, name));
    if (e is Apply) {
      return e.name == name || e.groups.any((g) => g.any((x) => _refs(x, name)));
    }
    return false;
  }

  /// « Pour i ← a à b pas p ». Si le pas utilise i (ex. « pas i*2 »),
  /// il donne directement la valeur suivante de i.
  void _for(For f) {
    final from = _num(_eval(f.from), f.line);
    final to = _num(_eval(f.to), f.line);
    final ref = f.step != null && _refs(f.step!, f.name);
    num stepValue = 1;
    var asc = true;
    if (f.step != null && !ref) {
      stepValue = _num(_eval(f.step!), f.line);
      if (stepValue == 0) {
        throw AlgoError('Le pas vaut 0 : la boucle n\'avance pas.', f.line);
      }
      asc = stepValue > 0;
    } else if (ref) {
      asc = from <= to;
    }
    ops++;
    num i = from;
    _set(f.name, i);
    while (asc ? i <= to : i >= to) {
      _set(f.name, i);
      _list(f.body);
      _tick(f.line);
      ops++;
      num nx;
      if (ref) {
        _set(f.name, i);
        nx = _num(_eval(f.step!), f.line);
        if (asc ? nx <= i : nx >= i) {
          throw AlgoError('Le pas ne fait pas avancer la boucle.', f.line);
        }
      } else {
        nx = i + stepValue;
      }
      i = nx;
    }
    _set(f.name, i);
  }

  bool _cond(Expr e) {
    final v = _eval(e);
    if (v is! bool) {
      throw AlgoError('La condition doit être Vrai ou Faux, pas ${fmt(v)}.', e.line);
    }
    return v;
  }

  Object? _lookup(String name) {
    final l = frames.last[name];
    if (l != null) return l;
    return frames.first[name];
  }

  void _set(String name, Object? v) => frames.last[name] = v;

  Object? _get(String name, int line) {
    final v = _lookup(name);
    if (v == null) {
      throw AlgoError('La variable « $name » n\'a pas encore de valeur.', line);
    }
    return v;
  }

  num _num(Object? v, int line) {
    if (v is num) return v;
    throw AlgoError(
        'Un nombre est attendu, mais on a ${v == null ? "une valeur vide" : "« ${fmt(v)} »"}.',
        line);
  }

  int _index(Object? v, int line) {
    if (v is int) return v;
    if (v is double && v == v.roundToDouble()) return v.toInt();
    throw AlgoError('Un indice doit être un entier, pas ${fmt(v)}.', line);
  }

  Object? _readValue(int line) {
    if (_in >= inputs.length) {
      throw AlgoError(
          'Lire : il n\'y a plus de valeur dans « Entrées ». Ajoute des valeurs séparées par des espaces.',
          line);
    }
    final s = inputs[_in++];
    final n = num.tryParse(s.replaceAll(',', '.'));
    if (n != null) return n;
    final low = norm(s);
    if (low == 'vrai') return true;
    if (low == 'faux') return false;
    return s;
  }

  Object? _copy(Object? v) =>
      v is List ? <Object?>[for (final x in v) _copy(x)] : v;

  void _grow(List<Object?> l, int i, int line) {
    if (i < 0) throw AlgoError('Indice négatif : $i.', line);
    if (i > 1000000) throw AlgoError('Indice trop grand : $i.', line);
    while (l.length <= i) {
      l.add(null);
    }
  }

  void _assign(LV lv, Object? v, bool copy) {
    if (lv.groups.isEmpty) {
      _set(lv.name, copy ? _copy(v) : v);
      return;
    }
    final idx = <int>[
      for (final g in lv.groups)
        for (final e in g) _index(_eval(e), lv.line),
    ];
    var base = _lookup(lv.name);
    if (base == null) {
      base = <Object?>[];
      _set(lv.name, base);
    }
    if (base is! List) {
      throw AlgoError('« ${lv.name} » n\'est pas un tableau.', lv.line);
    }
    var cur = base.cast<Object?>();
    for (var k = 0; k < idx.length - 1; k++) {
      _grow(cur, idx[k], lv.line);
      var nx = cur[idx[k]];
      if (nx == null) {
        nx = <Object?>[];
        cur[idx[k]] = nx;
      }
      if (nx is! List) {
        throw AlgoError('Trop d\'indices pour « ${lv.name} ».', lv.line);
      }
      cur = nx.cast<Object?>();
    }
    _grow(cur, idx.last, lv.line);
    cur[idx.last] = v;
  }

  Object? _eval(Expr e) {
    if (e is Num) return e.v;
    if (e is Str) return e.v;
    if (e is Bool) return e.v;
    if (e is Var) return _get(e.name, e.line);
    if (e is ListLit) return <Object?>[for (final x in e.items) _eval(x)];
    if (e is Un) {
      ops++;
      final v = _eval(e.e);
      if (e.op == 'non') {
        if (v is! bool) throw AlgoError('« non » s\'applique à Vrai ou Faux.', e.line);
        return !v;
      }
      return -_num(v, e.line);
    }
    if (e is Bin) return _bin(e);
    if (e is Apply) return _apply(e);
    throw AlgoError('Expression non gérée.');
  }

  bool _bool(Object? v, int line) {
    if (v is bool) return v;
    throw AlgoError('Vrai ou Faux attendu, pas ${fmt(v)}.', line);
  }

  bool _eq(Object? l, Object? r) {
    if (l is List && r is List) return fmt(l) == fmt(r);
    return l == r;
  }

  int _cmp(Object? l, Object? r, int line) {
    if (l is num && r is num) return l.compareTo(r);
    if (l is String && r is String) return l.compareTo(r);
    throw AlgoError('Comparaison impossible entre « ${fmt(l)} » et « ${fmt(r)} ».', line);
  }

  Object? _bin(Bin e) {
    if (e.op == 'et' || e.op == 'ou') {
      ops++;
      final l = _bool(_eval(e.l), e.line);
      if (e.op == 'et' && !l) return false;
      if (e.op == 'ou' && l) return true;
      return _bool(_eval(e.r), e.line);
    }
    ops++;
    final l = _eval(e.l);
    final r = _eval(e.r);
    switch (e.op) {
      case '+':
        if (l is String || r is String) return fmt(l) + fmt(r);
        return _num(l, e.line) + _num(r, e.line);
      case '-':
        return _num(l, e.line) - _num(r, e.line);
      case '*':
        return _num(l, e.line) * _num(r, e.line);
      case '/':
        final a = _num(l, e.line);
        final b = _num(r, e.line);
        if (b == 0) throw AlgoError('Division par zéro.', e.line);
        if (a is int && b is int && a % b == 0) return a ~/ b;
        return a / b;
      case 'div':
        final b = _num(r, e.line);
        if (b == 0) throw AlgoError('Division par zéro.', e.line);
        return (_num(l, e.line) / b).floor();
      case 'mod':
        final b = _num(r, e.line);
        if (b == 0) throw AlgoError('Division par zéro.', e.line);
        return _num(l, e.line) % b;
      case '^':
        return math.pow(_num(l, e.line), _num(r, e.line));
      case '=':
        return _eq(l, r);
      case '<>':
        return !_eq(l, r);
      case '<':
        return _cmp(l, r, e.line) < 0;
      case '>':
        return _cmp(l, r, e.line) > 0;
      case '<=':
        return _cmp(l, r, e.line) <= 0;
      case '>=':
        return _cmp(l, r, e.line) >= 0;
    }
    throw AlgoError('Opérateur inconnu : ${e.op}.', e.line);
  }

  Object? _apply(Apply e) {
    final base = _lookup(e.name);
    if (base != null) {
      Object? cur = base;
      for (final g in e.groups) {
        for (final ie in g) {
          final i = _index(_eval(ie), e.line);
          if (cur is! List) {
            throw AlgoError('« ${e.name} » n\'est pas un tableau (ou trop d\'indices).', e.line);
          }
          if (i < 0 || i >= cur.length) {
            throw AlgoError(
                'Indice hors limites : ${e.name}($i) alors que la taille est ${cur.length}.',
                e.line);
          }
          cur = cur[i];
          if (cur == null) {
            throw AlgoError('La case ${e.name}($i) n\'a pas encore de valeur.', e.line);
          }
        }
      }
      return cur;
    }
    if (e.groups.length == 1 && e.kinds[0] == '(') {
      final args = [for (final a in e.groups[0]) _eval(a)];
      final f = prog.funcs[norm(e.name)];
      if (f != null) return _call(f, args, e.line);
      final b = _builtin(norm(e.name), args, e.line);
      if (!identical(b, _none)) return b;
    }
    throw AlgoError('« ${e.name} » n\'est ni un tableau, ni une fonction connue.', e.line);
  }

  Object? _call(FuncDef f, List<Object?> args, int line) {
    if (frames.length > 300) {
      throw AlgoError('Récursion trop profonde (plus de 300 appels).', line);
    }
    if (args.length != f.params.length) {
      throw AlgoError(
          '« ${f.name} » attend ${f.params.length} valeur(s), pas ${args.length}.', line);
    }
    ops++;
    final frame = <String, Object?>{
      for (var i = 0; i < args.length; i++) f.params[i]: args[i],
    };
    frames.add(frame);
    try {
      _list(f.body);
      return null;
    } on _Return catch (r) {
      return r.value;
    } finally {
      frames.removeLast();
    }
  }

  Object? _builtin(String n, List<Object?> a, int line) {
    void need(int k) {
      if (a.length != k) {
        throw AlgoError('« $n » attend $k valeur(s), pas ${a.length}.', line);
      }
    }

    switch (n) {
      case 'abs':
        need(1);
        return _num(a[0], line).abs();
      case 'racine':
      case 'sqrt':
        need(1);
        final v = _num(a[0], line);
        if (v < 0) throw AlgoError('Racine d\'un nombre négatif.', line);
        return math.sqrt(v);
      case 'ent':
      case 'floor':
      case 'partie_entiere':
        need(1);
        return _num(a[0], line).floor();
      case 'min':
        need(2);
        return math.min(_num(a[0], line), _num(a[1], line));
      case 'max':
        need(2);
        return math.max(_num(a[0], line), _num(a[1], line));
      case 'longueur':
      case 'taille':
        need(1);
        final v = a[0];
        if (v is List) return v.length;
        if (v is String) return v.length;
        throw AlgoError('« $n » attend un tableau ou un texte.', line);
    }
    return _none;
  }
}

Program parseProgram(String src) => Parser(tokenize(src)).parseProgram();

List<String> splitInputs(String text) =>
    text.split(RegExp(r'\s+')).where((s) => s.isNotEmpty).toList();

RunResult runProgram(String src,
    {List<String> inputs = const [], bool trace = false}) {
  try {
    final prog = parseProgram(src);
    return Interpreter(prog, inputs: inputs, trace: trace).run();
  } on AlgoError catch (e) {
    return RunResult([], e.message, e.line, 0, 0, [], false);
  }
}
