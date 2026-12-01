import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:heritage_lens/core/config/env.dart';
import 'package:heritage_lens/core/storage/model_cache.dart';
import 'package:heritage_lens/core/storage/public_file_urls.dart';

final publicFileUrlsProvider = Provider<PublicFileUrls>(
  (ref) => PublicFileUrls(ref.watch(envProvider).storagePublicBaseUrl),
);

final modelCacheProvider = Provider<ModelCache>((ref) => ModelCache());
