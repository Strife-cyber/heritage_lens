import 'package:flutter/rendering.dart';

/// Builds the public read URL of a stored object. No credentials involved.
class PublicFileUrls {
  const PublicFileUrls(this.baseUrl);

  final String baseUrl;

  /// Null when there is no object or no configured bucket to read it from.
  String? urlFor(String? path) {
    debugPrint('Baseurl: $baseUrl');
    if (path == null || path.isEmpty || baseUrl.isEmpty) return null;
    final base = baseUrl.replaceFirst(RegExp(r'/+$'), '');
    final encoded = path.split('/').map(Uri.encodeComponent).join('/');
    return '$base/$encoded';
  }
}
