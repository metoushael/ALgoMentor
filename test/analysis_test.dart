import 'package:algomentor/analysis.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  List<Sample> make(int Function(int) f) =>
      [for (final n in [10, 20, 40, 80, 160]) Sample(n, f(n), null)];

  test('classification', () {
    expect(classify(make((n) => 5 * n + 3))!.label, 'O(n)');
    expect(classify(make((n) => 2 * n * n + n))!.label, 'O(n²)');
    expect(classify(make((n) => 7))!.label, 'O(1)');
  });
}
