import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _arb(String language) =>
    jsonDecode(File('lib/core/l10n/app_$language.arb').readAsStringSync()) as Map<String, dynamic>;

Set<String> _keys(Map<String, dynamic> arb) => arb.keys.where((k) => !k.startsWith('@')).toSet();

void main() {
  test('French and English translate the same keys, none empty', () {
    final fr = _arb('fr');
    final en = _arb('en');

    expect(_keys(en), _keys(fr));
    for (final arb in [fr, en]) {
      expect(_keys(arb).where((k) => (arb[k] as String).trim().isEmpty), isEmpty);
    }
  });
}
