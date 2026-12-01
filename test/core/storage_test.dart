import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:fluppy/fluppy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heritage_lens/core/storage/file_uploader.dart';
import 'package:heritage_lens/core/storage/fluppy_file_uploader.dart';
import 'package:heritage_lens/core/storage/model_cache.dart';
import 'package:heritage_lens/core/storage/public_file_urls.dart';
import 'package:heritage_lens/core/storage/upload_signer.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _Signer implements UploadSigner {
  final signed = <String>[];

  @override
  Future<UploadParameters> signUpload(String key, String contentType) async {
    signed.add('$key $contentType');
    return UploadParameters(method: 'PUT', url: 'https://s3.test/$key');
  }

  @override
  Future<CreateMultipartUploadResult> createMultipart(String key, String contentType) =>
      throw UnimplementedError();
  @override
  Future<SignPartResult> signPart(String key, String uploadId, int partNumber) =>
      throw UnimplementedError();
  @override
  Future<List<S3Part>> listParts(String key, String uploadId) => throw UnimplementedError();
  @override
  Future<CompleteMultipartResult> completeMultipart(String key, String id, List<S3Part> parts) =>
      throw UnimplementedError();
  @override
  Future<void> abortMultipart(String key, String uploadId) async {}
}

class _Adapter implements HttpClientAdapter {
  _Adapter(this.status);

  final int status;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    await requestStream?.drain<void>();
    requests.add(options);
    return ResponseBody.fromString(
      '',
      status,
      headers: {
        'etag': ['"abc"'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late Directory directory;

  setUp(() async => directory = await Directory.systemTemp.createTemp('hl_test'));
  tearDown(() => directory.delete(recursive: true));

  group('PublicFileUrls', () {
    test('joins and encodes the object key', () {
      expect(
        const PublicFileUrls('https://cdn.test/b//').urlFor('artifacts/a 1/model.glb'),
        'https://cdn.test/b/artifacts/a%201/model.glb',
      );
    });

    test('is null without a key or a configured bucket', () {
      expect(const PublicFileUrls('https://cdn.test').urlFor(null), isNull);
      expect(const PublicFileUrls('https://cdn.test').urlFor(''), isNull);
      expect(const PublicFileUrls('').urlFor('a.jpg'), isNull);
    });
  });

  group('FluppyFileUploader', () {
    Future<File> source() => File('${directory.path}/m.glb').writeAsBytes([1, 2, 3]);

    FluppyFileUploader uploader(_Signer signer, _Adapter adapter) =>
        FluppyFileUploader(signer, dio: () => Dio()..httpClientAdapter = adapter);

    test('puts the file at the presigned URL of its key', () async {
      final signer = _Signer();
      final adapter = _Adapter(200);

      final stored = await uploader(signer, adapter).upload(
        path: 'artifacts/a/model.glb',
        filePath: (await source()).path,
        contentType: 'model/gltf-binary',
      );

      expect(stored.sizeBytes, 3);
      expect(signer.signed, ['artifacts/a/model.glb model/gltf-binary']);
      expect(adapter.requests.single.uri.toString(), 'https://s3.test/artifacts/a/model.glb');
      expect(adapter.requests.single.method, 'PUT');
    });

    test('reports a rejected upload as an UploadException', () async {
      final upload = uploader(
        _Signer(),
        _Adapter(403),
      ).upload(path: 'k', filePath: (await source()).path, contentType: 'text/plain');

      await expectLater(upload, throwsA(isA<UploadException>()));
    });

    test('reports a missing file as an UploadException', () async {
      final upload = uploader(
        _Signer(),
        _Adapter(200),
      ).upload(path: 'k', filePath: '${directory.path}/missing', contentType: 'text/plain');

      await expectLater(upload, throwsA(isA<UploadException>()));
    });
  });

  group('ModelCache', () {
    const url = 'https://cdn.test/model.glb';

    ModelCache cache(Future<http.Response> Function(http.Request) handler) =>
        ModelCache(client: MockClient(handler), root: () async => directory);

    test('downloads once for simultaneous callers', () async {
      var downloads = 0;
      final models = cache((request) async {
        downloads++;
        return http.Response.bytes([7], 200);
      });

      final urls = await Future.wait([models.localUrl(url), models.localUrl(url)]);

      expect(downloads, 1);
      expect(urls.first, urls.last);
      expect(await File.fromUri(Uri.parse(urls.first!)).readAsBytes(), [7]);
    });

    test('downloads again only when the server copy changed', () async {
      var etag = '1';
      var downloads = 0;
      final models = cache((request) async {
        if (request.method == 'GET') downloads++;
        return http.Response.bytes([downloads], 200, headers: {'etag': etag});
      });

      await models.localUrl(url);
      await models.localUrl(url);
      expect(downloads, 1);

      etag = '2';
      await models.localUrl(url);
      expect(downloads, 2);
    });

    test('keeps the cached copy when offline', () async {
      var online = true;
      final models = cache((request) async {
        if (!online) throw const SocketException('offline');
        return http.Response.bytes([7], 200);
      });
      final first = await models.localUrl(url);

      online = false;

      expect(await models.localUrl(url), first);
    });

    test('fails and leaves nothing behind when there is no copy', () async {
      final models = cache((request) async => http.Response('', 404));

      await expectLater(models.localUrl(url), throwsA(isA<HttpException>()));
      expect(directory.listSync(recursive: true).whereType<File>(), isEmpty);
    });

    test('has nothing to give without a URL', () async {
      expect(await cache((_) async => http.Response('', 200)).localUrl('  '), isNull);
    });
  });
}
