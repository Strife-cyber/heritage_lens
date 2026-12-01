import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Keeps the layers apart: see "App architecture" in AGENTS.md.
void main() {
  final files = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart') && !f.path.contains('app_localizations'))
      .toList();

  List<String> violations(bool Function(String path) applies, List<String> forbidden) => [
    for (final file in files)
      if (applies(file.path.replaceAll(r'\', '/')))
        for (final line in file.readAsLinesSync())
          if (line.startsWith('import ') && forbidden.any(line.contains)) '${file.path}: $line',
  ];

  test('core does not depend on features or app', () {
    expect(
      violations((p) => p.startsWith('lib/core/'), [
        'heritage_lens/features/',
        'heritage_lens/app/',
      ]),
      isEmpty,
    );
  });

  test('domain holds no UI, state management or outer layer', () {
    expect(
      violations((p) => p.contains('/domain/'), [
        'material_ui',
        'riverpod',
        '/data/',
        '/application/',
        '/presentation/',
      ]),
      // The auth failure messages are localized in the domain.
      everyElement(isNot(contains('/data/'))),
    );
  });

  test('data does not depend on presentation or application', () {
    expect(violations((p) => p.contains('/data/'), ['/presentation/', '/application/']), isEmpty);
  });

  test('presentation never talks to Firestore or the Firebase wrapper', () {
    expect(
      violations((p) => p.contains('/presentation/'), ['cloud_firestore', 'core/firebase/']),
      isEmpty,
    );
  });

  test('features do not depend on the app composition', () {
    expect(violations((p) => p.startsWith('lib/features/'), ['heritage_lens/app/']), isEmpty);
  });
}
