import 'package:algomentor/cours.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('le cours est chargé et la recherche trouve le bon chapitre', () async {
    final cours = await Cours.load();
    expect(cours.pages.length, greaterThan(100));
    expect(cours.search('tri par fusion'), contains('Chapitre 2'));
    expect(cours.search('empiler une pile'), contains('Chapitre 3'));
  });
}
