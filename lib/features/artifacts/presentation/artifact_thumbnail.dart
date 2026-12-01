import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:heritage_lens/core/storage/storage_providers.dart';
import 'package:heritage_lens/core/widgets/remote_image.dart';
import 'package:heritage_lens/features/artifacts/domain/artifact.dart';
import 'package:material_ui/material_ui.dart';

class ArtifactThumbnail extends ConsumerWidget {
  const ArtifactThumbnail({super.key, required this.artifact});

  final Artifact artifact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final url = ref.watch(publicFileUrlsProvider).urlFor(artifact.thumbnailPath);

    return RemoteImage(url: url);
  }
}
