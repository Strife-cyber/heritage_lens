import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:target_ar_platform_interface/target_ar_platform_interface.dart';

/// Turns an [ArSource] into a file on the device, because native code only
/// ever receives local paths.
abstract interface class ArSourceResolver {
  /// A local path to the model or image [source] points at.
  ///
  /// Throws [AssetLoadError] if the file cannot be obtained.
  Future<String> resolveFile(ArSource source);

  /// A local path to the Vuforia database `.xml` that [database] points at,
  /// with its `.dat` file next to it.
  ///
  /// Throws [TargetLoadError] if the database cannot be obtained.
  Future<String> resolveTargetDatabase(ArSource database);
}

/// Why a source could not be turned into a file. Kept private: callers see an
/// [AssetLoadError] or [TargetLoadError] with the same message.
class _SourceFailure implements Exception {
  _SourceFailure(this.message);

  final String message;
}

/// Resolves sources into the app's cache directory.
///
///  * a file on the device is used where it is;
///  * an asset is copied out of the app bundle;
///  * a URL is downloaded (HTTPS only, with a size limit) and reused on the
///    next call. The cache is keyed by URL, so a changed file needs a new URL.
class CachedSourceResolver implements ArSourceResolver {
  /// Every argument is optional; tests replace them.
  CachedSourceResolver({
    http.Client? client,
    AssetBundle? assetBundle,
    Future<Directory> Function()? cacheDirectory,
    this.maxDownloadBytes = defaultMaxDownloadBytes,
    this.downloadTimeout = const Duration(seconds: 30),
  }) : _providedClient = client,
       _assetBundle = assetBundle ?? rootBundle,
       _cacheDirectory = cacheDirectory ?? getApplicationCacheDirectory;

  /// The largest download accepted, in bytes (64 MiB).
  static const int defaultMaxDownloadBytes = 64 * 1024 * 1024;

  /// A download is abandoned when nothing arrives for this long.
  final Duration downloadTimeout;

  final int maxDownloadBytes;

  final http.Client? _providedClient;

  // Created only when a download is first needed.
  late final http.Client _client = _providedClient ?? http.Client();

  final AssetBundle _assetBundle;
  final Future<Directory> Function() _cacheDirectory;

  // Downloads of the same file that overlap share one request.
  final Map<String, Future<File>> _downloadsInFlight = {};

  @override
  Future<String> resolveFile(ArSource source) async {
    try {
      return (await _fileFor(source)).path;
    } on _SourceFailure catch (failure) {
      throw AssetLoadError(failure.message);
    }
  }

  @override
  Future<String> resolveTargetDatabase(ArSource database) async {
    try {
      return (await _databaseFor(database)).path;
    } on _SourceFailure catch (failure) {
      throw TargetLoadError(failure.message);
    }
  }

  Future<File> _fileFor(ArSource source) async {
    return switch (source) {
      FileSource(:final path) => _existingFile(path),
      AssetSource(:final assetPath) => _copyAsset(assetPath, await _folder('assets')),
      UrlSource(:final url) => _download(url, await _folder('downloads')),
    };
  }

  /// The `.xml` of a database, with its `.dat` placed beside it. Vuforia finds
  /// the `.dat` by the `.xml`'s name, so both keep their plain names inside a
  /// folder that is unique to the database.
  Future<File> _databaseFor(ArSource database) async {
    switch (database) {
      case FileSource(:final path):
        final xml = await _existingFile(path);
        await _existingFile(p.setExtension(path, '.dat'));
        return xml;
      case AssetSource(:final assetPath):
        final folder = await _folder(p.join('databases', _hash(assetPath)));
        final xml = await _copyAsset(assetPath, folder, fileName: p.basename(assetPath));
        final datPath = p.setExtension(assetPath, '.dat');
        await _copyAsset(datPath, folder, fileName: p.basename(datPath));
        return xml;
      case UrlSource(:final url):
        final folder = await _folder(p.join('databases', _hash(url.toString())));
        final xml = await _download(url, folder, fileName: p.url.basename(url.path));
        final datUrl = url.replace(path: p.url.setExtension(url.path, '.dat'));
        await _download(datUrl, folder, fileName: p.url.basename(datUrl.path));
        return xml;
    }
  }

  Future<File> _existingFile(String path) async {
    final file = File(path);
    if (!await file.exists()) {
      throw _SourceFailure('The file "$path" does not exist.');
    }
    return file;
  }

  Future<Directory> _folder(String name) async {
    final root = await _cacheDirectory();
    return Directory(p.join(root.path, 'target_ar', name)).create(recursive: true);
  }

  /// Copies an asset into [folder], leaving an identical copy alone. Without a
  /// [fileName] the file is named after the asset's full path, so assets with
  /// the same name in different folders do not collide.
  Future<File> _copyAsset(String assetPath, Directory folder, {String? fileName}) async {
    final ByteData data;
    try {
      data = await _assetBundle.load(assetPath);
    } on FlutterError {
      throw _SourceFailure('The asset "$assetPath" is not in the app bundle.');
    } on PlatformException {
      throw _SourceFailure('The asset "$assetPath" could not be read.');
    }
    final bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    final name = fileName ?? '${_hash(assetPath)}_${p.basename(assetPath)}';
    final file = File(p.join(folder.path, name));
    if (!await _hasContent(file, bytes)) {
      await _writeAtomically(file, bytes);
    }
    return file;
  }

  Future<bool> _hasContent(File file, Uint8List bytes) async {
    if (!await file.exists() || await file.length() != bytes.length) {
      return false;
    }
    final existing = await file.readAsBytes();
    for (var i = 0; i < bytes.length; i++) {
      if (existing[i] != bytes[i]) {
        return false;
      }
    }
    return true;
  }

  Future<void> _writeAtomically(File file, Uint8List bytes) async {
    final partial = File('${file.path}.part');
    await partial.writeAsBytes(bytes, flush: true);
    await partial.rename(file.path);
  }

  Future<File> _download(Uri url, Directory folder, {String? fileName}) {
    final name = fileName ?? '${_hash(url.toString())}${p.url.extension(url.path)}';
    final file = File(p.join(folder.path, name));
    return _downloadsInFlight.putIfAbsent(
      file.path,
      () => _downloadOnce(url, file).whenComplete(() {
        // A block body: returning the removed future would make it wait on itself.
        _downloadsInFlight.remove(file.path);
      }),
    );
  }

  Future<File> _downloadOnce(Uri url, File destination) async {
    if (await destination.exists()) {
      return destination;
    }
    if (url.scheme != 'https') {
      throw _SourceFailure('Only https URLs are allowed, got "$url".');
    }

    final partial = File('${destination.path}.part');
    try {
      final response = await _client.send(http.Request('GET', url)).timeout(downloadTimeout);
      if (response.statusCode != 200) {
        throw _SourceFailure('Downloading "$url" failed with status ${response.statusCode}.');
      }
      final declaredSize = response.contentLength;
      if (declaredSize != null && declaredSize > maxDownloadBytes) {
        throw _SourceFailure('"$url" is $declaredSize bytes, over the $maxDownloadBytes limit.');
      }
      await _saveWithinLimit(response.stream, partial, url);
      await partial.rename(destination.path);
      return destination;
    } on TimeoutException {
      await _deleteQuietly(partial);
      throw _SourceFailure('Downloading "$url" timed out.');
    } on http.ClientException catch (error) {
      await _deleteQuietly(partial);
      throw _SourceFailure('Could not download "$url": ${error.message}');
    } on IOException catch (error) {
      await _deleteQuietly(partial);
      throw _SourceFailure('Could not save "$url": $error');
    } on _SourceFailure {
      await _deleteQuietly(partial);
      rethrow;
    }
  }

  /// Writes [chunks] to [file], stopping as soon as more than the limit has
  /// arrived, which also covers servers that do not announce a size.
  Future<void> _saveWithinLimit(Stream<List<int>> chunks, File file, Uri url) async {
    final sink = file.openWrite();
    var received = 0;
    try {
      await for (final chunk in chunks.timeout(downloadTimeout)) {
        received += chunk.length;
        if (received > maxDownloadBytes) {
          throw _SourceFailure('"$url" is larger than the $maxDownloadBytes byte limit.');
        }
        sink.add(chunk);
      }
    } finally {
      await sink.close().then((_) {}, onError: (_) {});
    }
  }

  Future<void> _deleteQuietly(File file) async {
    try {
      if (await file.exists()) {
        await file.delete();
      }
    } on IOException {
      // A leftover partial file is harmless: it is never read.
    }
  }

  String _hash(String text) => sha256.convert(utf8.encode(text)).toString().substring(0, 16);
}
