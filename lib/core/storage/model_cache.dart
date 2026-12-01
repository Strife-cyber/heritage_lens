import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

/// Keeps downloaded 3D models on disk and refreshes them when the server's copy
/// changes. A cached copy is always preferred to failing (offline use).
class ModelCache {
  ModelCache({http.Client? client, Future<Directory> Function()? root})
    : _client = client ?? http.Client(),
      _root = root ?? getApplicationDocumentsDirectory;

  final http.Client _client;
  final Future<Directory> Function() _root;
  final Map<String, Future<String>> _inFlight = {};

  static const _timeout = Duration(seconds: 60);
  static const _headTimeout = Duration(seconds: 5);

  /// The `file://` URL of the local copy of [remoteUrl], or null without a URL.
  Future<String?> localUrl(String? remoteUrl) async {
    final url = remoteUrl?.trim();
    if (url == null || url.isEmpty) return null;

    // Two callers asking for the same model share one download.
    // A block body: returning the removed future would make it wait on itself.
    return _inFlight[url] ??= _resolve(url).whenComplete(() {
      _inFlight.remove(url);
    });
  }

  Future<String> _resolve(String url) async {
    final uri = Uri.parse(url);
    final root = await _root();
    final directory = await Directory('${root.path}/3d_models_cache').create(recursive: true);
    final key = sha256.convert(utf8.encode(url)).toString();
    final model = File('${directory.path}/$key${_extension(uri)}');
    final meta = File('${directory.path}/$key.meta.json');

    if (await model.exists() && await _isFresh(uri, meta)) return model.uri.toString();

    try {
      await _download(uri, model, meta);
    } catch (_) {
      if (!await model.exists()) rethrow;
    }
    return model.uri.toString();
  }

  Future<bool> _isFresh(Uri uri, File meta) async {
    try {
      final head = await _client.head(uri).timeout(_headTimeout);
      if (head.statusCode < 200 || head.statusCode >= 300) return true;

      final etag = head.headers['etag'];
      final modified = head.headers['last-modified'];
      if (etag == null && modified == null) return true;

      final cached = await _readMeta(meta);
      return (etag != null && etag == cached['etag']) ||
          (modified != null && modified == cached['lastModified']);
    } catch (_) {
      return true;
    }
  }

  /// Streams to a temporary file, so a large model is never held in memory and
  /// an interrupted download never replaces a good copy.
  Future<void> _download(Uri uri, File model, File meta) async {
    final response = await _client.send(http.Request('GET', uri)).timeout(_timeout);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw HttpException('Failed to download model: ${response.statusCode}', uri: uri);
    }

    final temporary = File('${model.path}.download');
    try {
      await response.stream.timeout(_timeout).pipe(temporary.openWrite());
      await temporary.rename(model.path);
    } catch (_) {
      if (await temporary.exists()) await temporary.delete();
      rethrow;
    }
    await meta.writeAsString(
      jsonEncode({
        'etag': response.headers['etag'],
        'lastModified': response.headers['last-modified'],
      }),
      flush: true,
    );
  }

  Future<Map<String, dynamic>> _readMeta(File meta) async {
    try {
      return (jsonDecode(await meta.readAsString()) as Map).cast<String, dynamic>();
    } catch (_) {
      return const {};
    }
  }

  String _extension(Uri uri) {
    final path = uri.path.toLowerCase();
    for (final extension in const ['.glb', '.gltf', '.obj', '.fbx']) {
      if (path.endsWith(extension)) return extension;
    }
    return '.glb';
  }
}
