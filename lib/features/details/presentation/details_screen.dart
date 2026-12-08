import 'package:flutter_3d_controller/flutter_3d_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:heritage_lens/core/analytics/analytics.dart';
import 'package:heritage_lens/core/config/env.dart';
import 'package:heritage_lens/core/l10n/l10n.dart';
import 'package:heritage_lens/core/navigation/app_routes.dart';
import 'package:heritage_lens/core/theme/app_text_styles.dart';
import 'package:heritage_lens/core/widgets/app_button.dart';
import 'package:heritage_lens/core/widgets/coming_soon_modal.dart';
import 'package:heritage_lens/features/ar/presentation/ar_not_compatible.dart';
import 'package:heritage_lens/features/artifacts/application/artifact_providers.dart';
import 'package:heritage_lens/features/artifacts/application/engagement_providers.dart';
import 'package:heritage_lens/features/artifacts/application/model_providers.dart';
import 'package:heritage_lens/features/artifacts/domain/artifact.dart';
import 'package:heritage_lens/features/auth/presentation/require_signed_in.dart';
import 'package:heritage_lens/features/details/presentation/comments_section.dart';
import 'package:heritage_lens/features/details/presentation/model_viewer.dart';
import 'package:material_ui/material_ui.dart';

class DetailsScreen extends ConsumerWidget {
  const DetailsScreen({super.key, required this.artifactId});

  final String artifactId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(artifactProvider(artifactId))
        .when(
          loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
          error: (error, stackTrace) => _Message(context.l10n.artifactLoadError),
          data: (artifact) => artifact == null
              ? _Message(context.l10n.artifactNotFound)
              : _ArtifactDetails(artifact: artifact),
        );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          onPressed: () => context.popOrGoToDiscover(),
          icon: const Icon(Icons.arrow_back),
          tooltip: context.l10n.actionBack,
        ),
      ),
      body: Center(child: Text(text, style: AppText.bodyM())),
    );
  }
}

class _ArtifactDetails extends ConsumerStatefulWidget {
  const _ArtifactDetails({required this.artifact});

  final Artifact artifact;

  @override
  ConsumerState<_ArtifactDetails> createState() => _ArtifactDetailsState();
}

class _ArtifactDetailsState extends ConsumerState<_ArtifactDetails> {
  final _modelController = Flutter3DController();
  bool _isModelExpanded = false;
  bool _isTogglingLike = false;
  bool _isTogglingFavorite = false;

  Artifact get _artifact => widget.artifact;

  void _track(String event) =>
      ref.read(analyticsProvider).event(event, {'artifact_id': _artifact.id});

  @override
  void initState() {
    super.initState();
    _track('artifact_view');
  }

  Future<void> _toggleLike() async {
    if (_isTogglingLike) return;
    final user = requireSignedIn(context, ref, context.l10n.signInToLike);
    if (user == null) return;

    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    setState(() => _isTogglingLike = true);
    try {
      await ref.read(engagementRepositoryProvider).toggleLike(_artifact.id, user.uid);
      if (mounted) _track('like_toggle');
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.likeError)));
    } finally {
      if (mounted) setState(() => _isTogglingLike = false);
    }
  }

  Future<void> _toggleFavorite() async {
    if (_isTogglingFavorite) return;
    final user = requireSignedIn(context, ref, context.l10n.signInRequired);
    if (user == null) return;

    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    setState(() => _isTogglingFavorite = true);
    try {
      final added = await ref
          .read(engagementRepositoryProvider)
          .toggleFavorite(_artifact.id, user.uid);
      if (mounted) _track(added ? 'favorite_add' : 'favorite_remove');
      messenger.showSnackBar(
        SnackBar(content: Text(added ? l10n.favoriteAdded : l10n.favoriteRemoved)),
      );
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.favoriteError)));
    } finally {
      if (mounted) setState(() => _isTogglingFavorite = false);
    }
  }

  /// AR needs a license key in the build and a model; otherwise it stays the
  /// "coming soon" it has always been.
  Future<void> _viewInAr() async {
    String? url;
    if (ref.read(envProvider).vuforiaLicenseKey.isNotEmpty) {
      try {
        url = await ref.read(modelUrlProvider(_artifact.id).future);
      } catch (_) {
        url = null;
      }
    }
    if (!mounted) return;
    if (url == null) return showComingSoonModal(context);

    arNotCompatibleModal(context, (dialogContext) {
      Navigator.of(dialogContext).pop();
      _track('ar_open');
      context.pushAr(_artifact.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.sizeOf(context).height;
    final text = ref
        .watch(
          artifactTextProvider((artifactId: _artifact.id, language: _artifact.defaultLanguage)),
        )
        .value;
    final isLiked = ref.watch(isLikedProvider(_artifact.id)).value ?? false;
    final isFavorite = ref.watch(favoriteIdsProvider).value?.contains(_artifact.id) ?? false;

    final title = text?.title.isNotEmpty == true ? text!.title : _artifact.title;
    final description = text?.description.isNotEmpty == true
        ? text!.description
        : _artifact.summary;

    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          IconButton(
                            onPressed: () => context.popOrGoToDiscover(),
                            icon: const Icon(Icons.arrow_back),
                            tooltip: context.l10n.actionBack,
                          ),
                          GestureDetector(
                            onTap: _toggleFavorite,
                            child: _isTogglingFavorite
                                ? const _Spinner()
                                : Icon(
                                    isFavorite ? Icons.bookmark : Icons.bookmark_outline,
                                    color: isFavorite ? Colors.yellow : Colors.black,
                                    semanticLabel: context.l10n.favoriteAction,
                                  ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: height * 0.55,
                      width: double.infinity,
                      child: _isModelExpanded
                          ? null
                          : Stack(
                              children: [
                                Positioned.fill(
                                  child: ModelViewer(
                                    artifactId: _artifact.id,
                                    controller: _modelController,
                                    height: height * 0.55,
                                  ),
                                ),
                                Positioned(
                                  top: 12,
                                  right: 12,
                                  child: _ExpandButton(
                                    expanded: false,
                                    onTap: () => setState(() => _isModelExpanded = true),
                                  ),
                                ),
                              ],
                            ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 24, 24, 120),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 20),
                          Text(title, style: AppText.titleM()),
                          const SizedBox(height: 8),
                          Text('${_artifact.origin} - ${_artifact.era}', style: AppText.bodyMG()),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: _toggleLike,
                                child: Row(
                                  children: [
                                    if (_isTogglingLike)
                                      const _Spinner()
                                    else
                                      Icon(
                                        isLiked ? Icons.favorite : Icons.favorite_outline,
                                        color: isLiked ? Colors.red : Colors.grey[500],
                                        semanticLabel: context.l10n.likeAction,
                                      ),
                                    const SizedBox(width: 8),
                                    Text(
                                      _artifact.likeCount.toString(),
                                      style: AppText.bodySNB().copyWith(color: Colors.grey[500]),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 16),
                              Icon(Icons.comment_outlined, color: Colors.grey[500]),
                              const SizedBox(width: 8),
                              Text(
                                _artifact.commentCount.toString(),
                                style: AppText.bodySNB().copyWith(color: Colors.grey[500]),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Text(context.l10n.description, style: AppText.emphasis()),
                          const SizedBox(height: 8),
                          Text(
                            description.replaceAll('\n\n', '\n'),
                            style: AppText.bodySNB().copyWith(
                              color: Colors.grey[500],
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 24),
                          CommentsSection(artifactId: _artifact.id),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (!_isModelExpanded)
              Positioned(
                left: 24,
                right: 24,
                bottom: 16,
                child: AppButton(onPressed: _viewInAr, child: Text(context.l10n.viewInAr)),
              ),
            if (_isModelExpanded)
              Positioned.fill(
                child: Container(
                  color: Colors.black.withValues(alpha: 0.88),
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: ModelViewer(
                          artifactId: _artifact.id,
                          controller: _modelController,
                          height: height,
                          loadingColor: Colors.white,
                        ),
                      ),
                      Positioned(
                        top: 12,
                        right: 12,
                        child: _ExpandButton(
                          expanded: true,
                          onTap: () => setState(() => _isModelExpanded = false),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Spinner extends StatelessWidget {
  const _Spinner();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2));
  }
}

class _ExpandButton extends StatelessWidget {
  const _ExpandButton({required this.expanded, required this.onTap});

  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.35),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(10))),
      child: InkWell(
        borderRadius: const BorderRadius.all(Radius.circular(10)),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Icon(
            expanded ? Icons.fullscreen_exit : Icons.fullscreen,
            semanticLabel: expanded ? context.l10n.collapseModel : context.l10n.expandModel,
            size: 22,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}
