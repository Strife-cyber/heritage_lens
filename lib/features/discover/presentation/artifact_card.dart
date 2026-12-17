import 'package:heritage_lens/core/navigation/app_routes.dart';
import 'package:heritage_lens/core/theme/app_text_styles.dart';
import 'package:heritage_lens/features/artifacts/domain/artifact.dart';
import 'package:heritage_lens/features/artifacts/presentation/artifact_thumbnail.dart';
import 'package:material_ui/material_ui.dart';

class ArtifactCard extends StatelessWidget {
  const ArtifactCard({super.key, required this.artifact});

  final Artifact artifact;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.pushArtifact(artifact.id),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(aspectRatio: 1, child: ArtifactThumbnail(artifact: artifact)),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    artifact.title,
                    style: AppText.bodyM().copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${artifact.origin} - ${artifact.era.toLowerCase()}',
                    style: AppText.bodySNB().copyWith(color: Colors.grey[500]),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    artifact.summary,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.bodySNB().copyWith(color: Colors.black, height: 1.4),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      _Counter(icon: Icons.favorite_outline, count: artifact.likeCount),
                      const SizedBox(width: 16),
                      _Counter(icon: Icons.comment_outlined, count: artifact.commentCount),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Counter extends StatelessWidget {
  const _Counter({required this.icon, required this.count});

  final IconData icon;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: Colors.grey[500]),
        const SizedBox(width: 8),
        Text('$count', style: AppText.bodySNB().copyWith(color: Colors.grey[500], height: 1.4)),
      ],
    );
  }
}
