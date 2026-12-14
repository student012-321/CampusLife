import 'package:campuslife/core/l10n/strings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('both languages define exactly the same keys', () {
    final fa = AppStrings.keys.toSet();
    final en = AppStrings.keysEn.toSet();
    expect(fa.difference(en).isEmpty, isTrue,
        reason: 'missing in en: ${fa.difference(en)}');
    expect(en.difference(fa).isEmpty, isTrue,
        reason: 'missing in fa: ${en.difference(fa)}');
  });

  test('placeholders are the same in both languages', () {
    final re = RegExp(r'\{[a-z]+\}');
    for (final k in AppStrings.keys) {
      final a =
          re.allMatches(AppStrings.get('fa', k)).map((m) => m.group(0)).toSet();
      final b =
          re.allMatches(AppStrings.get('en', k)).map((m) => m.group(0)).toSet();
      expect(a.length == b.length && a.containsAll(b), isTrue,
          reason: 'placeholder mismatch in $k');
    }
  });

  test('parameters are substituted and unknown keys fall back to the key', () {
    expect(AppStrings.get('en', 'x_of_y', {'x': 2, 'y': 3}), '2 of 3');
    expect(AppStrings.get('fa', 'x_of_y', {'x': '۲', 'y': '۳'}), '۲ از ۳');
    expect(AppStrings.get('fa', 'no_such_key'), 'no_such_key');
  });
}
