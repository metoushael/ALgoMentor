import 'package:algomentor/interp.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('minimum d\'un tableau', () {
    const src = '''
Algorithme minimum
Variables
  T : Tableau
  i, n, Min : Entier
Début
  Ecrire("Taille : ")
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
''';
    final r = runProgram(src, inputs: splitInputs('5 8 3 9 1 7'));
    expect(r.error, isNull);
    expect(r.output.last, 'Le minimum est : 1');
  });

  test('tri par insertion', () {
    const src = '''
Algorithme TriInsertion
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
  Ecrire("Trié : ", T)
Fin
''';
    final r = runProgram(src);
    expect(r.error, isNull);
    expect(r.output.last, 'Trié : [2, 3, 5, 6, 7]');
  });

  test('fonction récursive', () {
    const src = '''
Fonction fn(n : Entier) : Entier
Début
  Si n <= 0 Alors
    Retourne 1
  Fin Si
  Retourne fn(n - 1) + fn(n - 2)
Fin

Ecrire("fn(5) = ", fn(5))
''';
    final r = runProgram(src);
    expect(r.error, isNull);
    expect(r.output.last, 'fn(5) = 13');
  });

  test('pas multiplicatif', () {
    const src = '''
Algorithme logarithme
Début
  Lire(n)
  k ← 0
  Pour i ← 1 à n pas i * 2 Faire
    k ← k + 1
  Fin Pour
  Ecrire("Tours : ", k)
Fin
''';
    final r = runProgram(src, inputs: ['64']);
    expect(r.error, isNull);
    expect(r.output.last, 'Tours : 7');
  });

  test('erreurs claires', () {
    expect(runProgram('Ecrire(x)').error, contains('x'));
    expect(runProgram('Tant que Vrai Faire\n x ← 1\nFin Tant que').error,
        contains('Trop d'));
    expect(runProgram('Ecrire(1 / 0)').error, contains('zéro'));
  });
}
