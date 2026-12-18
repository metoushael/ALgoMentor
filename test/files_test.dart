import 'package:algomentor/files.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('noms de fichiers sûrs', () {
    expect(safeName('Résumé chap 1.pdf'), 'Résumé chap 1.pdf');
    expect(safeName('../../etc/passwd'), 'etcpasswd.txt');
    expect(safeName('virus.exe'), 'virus.txt');
    expect(safeName(''), 'fichier.txt');
    expect(isFileBlock('fichier:a.pdf'), isTrue);
    expect(isFileBlock('python'), isFalse);
  });

  test('un PDF est créé', () async {
    final bytes = await buildPdf(
        '# Titre\n\nTexte **gras** avec é, à, ←.\n\n- point\n\n| a | b |\n|---|---|\n| 1 | 2 |\n\n~~~\ncode\n~~~\n');
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
  });
}
