import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Loads the real fonts: the default test font is much wider and would report
/// overflows that users never see.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final file in files) {
      loader.addFont(File(file).readAsBytes().then(ByteData.sublistView));
    }
    await loader.load();
  }

  await load('Inria Serif', [
    'assets/fonts/InriaSerif-Regular.ttf',
    'assets/fonts/InriaSerif-Bold.ttf',
  ]);
  await load('Alike', ['assets/fonts/Alike-Regular.ttf']);
  await testMain();
}
