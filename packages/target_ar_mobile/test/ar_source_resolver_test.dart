import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:target_ar_mobile/src/ar_source_resolver.dart';
import 'package:target_ar_platform_interface/target_ar_platform_interface.dart';

/// An app bundle that holds exactly the assets a test puts in it.
class _FakeAssetBundle extends CachingAssetBundle {
  final assets = <String, List<int>>{};

  @override
  Future<ByteData> load(String key) async {
    final bytes = assets[key];
    if (bytes == null) {
      throw FlutterError('Unable to load asset: "$key".');
    }
    return ByteData.sublistView(Uint8List.fromList(bytes));
  }
}

void main() {
  late Directory cache;
  late _FakeAssetBundle bundle;
  late List<Uri> requested;
  late Map<String, List<int>> served;

  /// Answers every request from [served]: 404 for a URL that is not there.
  Future<http.StreamedResponse> serve(http.BaseRequest request, http.ByteStream _) async {
    requested.add(request.url);
    final body = served[request.url.toString()];
    if (body == null) {
      return http.StreamedResponse(const Stream.empty(), 404);
    }
    return http.StreamedResponse(Stream.value(body), 200, contentLength: body.length);
  }

  CachedSourceResolver makeResolver({
    MockClient? client,
    int maxDownloadBytes = CachedSourceResolver.defaultMaxDownloadBytes,
  }) {
    return CachedSourceResolver(
      client: client ?? MockClient.streaming(serve),
      assetBundle: bundle,
      cacheDirectory: () async => cache,
      maxDownloadBytes: maxDownloadBytes,
    );
  }

  setUp(() async {
    cache = await Directory.systemTemp.createTemp('target_ar_resolver_test');
    bundle = _FakeAssetBundle();
    requested = [];
    served = {};
  });

  tearDown(() => cache.delete(recursive: true));

  group('files on the device', () {
    test('are used where they are', () async {
      final file = File('${cache.path}/model.glb')..writeAsBytesSync([1, 2, 3]);

      expect(await makeResolver().resolveFile(ArSource.file(file.path)), file.path);
    });

    test('that do not exist are an AssetLoadError', () async {
      await expectLater(
        makeResolver().resolveFile(const ArSource.file('/nowhere/model.glb')),
        throwsA(isA<AssetLoadError>().having((e) => e.message, 'message', contains('nowhere'))),
      );
    });
  });

  group('assets', () {
    test('are copied into the cache with their content', () async {
      bundle.assets['assets/robot.glb'] = [9, 8, 7];

      final path = await makeResolver().resolveFile(const ArSource.asset('assets/robot.glb'));

      expect(path, startsWith(cache.path));
      expect(path, endsWith('robot.glb'));
      expect(File(path).readAsBytesSync(), [9, 8, 7]);
    });

    test('are copied to the same place every time', () async {
      bundle.assets['assets/robot.glb'] = [1];
      final resolver = makeResolver();

      final first = await resolver.resolveFile(const ArSource.asset('assets/robot.glb'));
      final second = await resolver.resolveFile(const ArSource.asset('assets/robot.glb'));

      expect(second, first);
    });

    test('are refreshed when the bundled content changes', () async {
      final resolver = makeResolver();
      bundle.assets['assets/robot.glb'] = [1, 2];
      final path = await resolver.resolveFile(const ArSource.asset('assets/robot.glb'));

      bundle.assets['assets/robot.glb'] = [3, 4];
      await resolver.resolveFile(const ArSource.asset('assets/robot.glb'));

      expect(File(path).readAsBytesSync(), [3, 4]);
    });

    test('with the same name in different folders do not overwrite each other', () async {
      bundle.assets['a/robot.glb'] = [1];
      bundle.assets['b/robot.glb'] = [2];
      final resolver = makeResolver();

      final a = await resolver.resolveFile(const ArSource.asset('a/robot.glb'));
      final b = await resolver.resolveFile(const ArSource.asset('b/robot.glb'));

      expect(a, isNot(b));
      expect(File(a).readAsBytesSync(), [1]);
      expect(File(b).readAsBytesSync(), [2]);
    });

    test('that are missing are an AssetLoadError naming the asset', () async {
      await expectLater(
        makeResolver().resolveFile(const ArSource.asset('assets/missing.glb')),
        throwsA(isA<AssetLoadError>().having((e) => e.message, 'message', contains('missing.glb'))),
      );
    });
  });

  group('downloads', () {
    final url = Uri.parse('https://models.test/robot.glb');

    test('are saved in the cache with their content', () async {
      served[url.toString()] = [5, 6, 7];

      final path = await makeResolver().resolveFile(ArSource.url(url));

      expect(path, startsWith(cache.path));
      expect(path, endsWith('.glb'));
      expect(File(path).readAsBytesSync(), [5, 6, 7]);
    });

    test('are fetched once and reused', () async {
      served[url.toString()] = [1];
      final resolver = makeResolver();

      final first = await resolver.resolveFile(ArSource.url(url));
      final second = await resolver.resolveFile(ArSource.url(url));

      expect(second, first);
      expect(requested, hasLength(1));
    });

    test('that overlap share one request', () async {
      served[url.toString()] = [1];
      final resolver = makeResolver();

      final paths = await Future.wait([
        resolver.resolveFile(ArSource.url(url)),
        resolver.resolveFile(ArSource.url(url)),
      ]);

      expect(paths[0], paths[1]);
      expect(requested, hasLength(1));
    });

    test('over plain http are refused without any request', () async {
      await expectLater(
        makeResolver().resolveFile(ArSource.url(Uri.parse('http://models.test/robot.glb'))),
        throwsA(isA<AssetLoadError>().having((e) => e.message, 'message', contains('https'))),
      );
      expect(requested, isEmpty);
    });

    test('with an error status are an AssetLoadError naming the status', () async {
      await expectLater(
        makeResolver().resolveFile(ArSource.url(url)),
        throwsA(isA<AssetLoadError>().having((e) => e.message, 'message', contains('404'))),
      );
    });

    test('announced as too large are refused', () async {
      served[url.toString()] = List.filled(100, 0);

      await expectLater(
        makeResolver(maxDownloadBytes: 50).resolveFile(ArSource.url(url)),
        throwsA(isA<AssetLoadError>().having((e) => e.message, 'message', contains('limit'))),
      );
    });

    test('too large without an announced size are stopped and leave nothing behind', () async {
      final client = MockClient.streaming((request, _) async {
        return http.StreamedResponse(
          Stream.fromIterable([List.filled(40, 0), List.filled(40, 0)]),
          200,
        );
      });

      await expectLater(
        makeResolver(client: client, maxDownloadBytes: 50).resolveFile(ArSource.url(url)),
        throwsA(isA<AssetLoadError>()),
      );

      final leftovers = cache.listSync(recursive: true).whereType<File>();
      expect(leftovers, isEmpty);
    });

    test('that fail on the network are an AssetLoadError', () async {
      final client = MockClient.streaming((request, _) async {
        throw http.ClientException('connection reset', request.url);
      });

      await expectLater(
        makeResolver(client: client).resolveFile(ArSource.url(url)),
        throwsA(
          isA<AssetLoadError>().having((e) => e.message, 'message', contains('connection reset')),
        ),
      );
    });

    test('can be retried after a failure', () async {
      final resolver = makeResolver();
      await expectLater(resolver.resolveFile(ArSource.url(url)), throwsA(isA<AssetLoadError>()));

      served[url.toString()] = [1];

      expect(File(await resolver.resolveFile(ArSource.url(url))).readAsBytesSync(), [1]);
    });
  });

  group('target databases', () {
    test('from assets are copied with their .dat beside the .xml', () async {
      bundle.assets['assets/targets/catalog.xml'] = [1];
      bundle.assets['assets/targets/catalog.dat'] = [2];

      final xml = await makeResolver().resolveTargetDatabase(
        const ArSource.asset('assets/targets/catalog.xml'),
      );

      expect(xml, endsWith('catalog.xml'));
      expect(File(xml).readAsBytesSync(), [1]);
      expect(File(xml.replaceFirst(RegExp(r'xml$'), 'dat')).readAsBytesSync(), [2]);
    });

    test('from assets without the .dat are a TargetLoadError', () async {
      bundle.assets['assets/targets/catalog.xml'] = [1];

      await expectLater(
        makeResolver().resolveTargetDatabase(const ArSource.asset('assets/targets/catalog.xml')),
        throwsA(isA<TargetLoadError>().having((e) => e.message, 'message', contains('.dat'))),
      );
    });

    test('from files need both the .xml and the .dat', () async {
      final xml = File('${cache.path}/catalog.xml')..writeAsBytesSync([1]);

      await expectLater(
        makeResolver().resolveTargetDatabase(ArSource.file(xml.path)),
        throwsA(isA<TargetLoadError>()),
      );

      File('${cache.path}/catalog.dat').writeAsBytesSync([2]);

      expect(await makeResolver().resolveTargetDatabase(ArSource.file(xml.path)), xml.path);
    });

    test('from a URL download the .xml and the .dat', () async {
      served['https://targets.test/catalog.xml'] = [1];
      served['https://targets.test/catalog.dat'] = [2];

      final xml = await makeResolver().resolveTargetDatabase(
        ArSource.url(Uri.parse('https://targets.test/catalog.xml')),
      );

      expect(File(xml).readAsBytesSync(), [1]);
      expect(requested.map((u) => u.path), unorderedEquals(['/catalog.xml', '/catalog.dat']));
      expect(File(xml.replaceFirst(RegExp(r'xml$'), 'dat')).readAsBytesSync(), [2]);
    });
  });
}
