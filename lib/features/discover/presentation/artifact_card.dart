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
            AspectRatio(
              aspectRatio: 1,
              child: Stack(
                children: [
                  Positioned.fill(child: ArtifactThumbnail(artifact: artifact)),
                  Positioned(
                    top: 16,
                    left: 16,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _Badge(
                          label: artifact.category.isNotEmpty ? artifact.category : artifact.era,
                          opacity: 0.7,
                        ),
                        if (artifact.category.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          _Badge(label: artifact.era, opacity: 0.55),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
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

class _Badge extends StatelessWidget {
  const _Badge({required this.label, required this.opacity});

  final String label;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: opacity),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label.toUpperCase(),
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w400,
          letterSpacing: 1,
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
