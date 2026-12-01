import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:heritage_lens/core/l10n/l10n.dart';
import 'package:heritage_lens/core/navigation/app_routes.dart';
import 'package:heritage_lens/core/theme/app_text_styles.dart';
import 'package:heritage_lens/core/widgets/app_button.dart';
import 'package:heritage_lens/core/widgets/coming_soon_modal.dart';
import 'package:heritage_lens/features/artifacts/application/artifact_providers.dart';
import 'package:heritage_lens/features/artifacts/application/engagement_providers.dart';
import 'package:heritage_lens/features/artifacts/domain/artifact.dart';
import 'package:heritage_lens/features/artifacts/presentation/artifact_thumbnail.dart';
import 'package:heritage_lens/features/auth/application/auth_providers.dart';
import 'package:heritage_lens/features/auth/presentation/logout_modal.dart';
import 'package:material_ui/material_ui.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final favorites = ref.watch(favoriteArtifactsProvider);
    final owned = ref.watch(ownedArtifactsProvider);
    final l10n = context.l10n;

    if (_isPending(user) || _isPending(favorites) || _isPending(owned)) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final firstName = (user.value?.displayName ?? '').trim().split(' ').first;
    final favoriteList = favorites.value ?? const <Artifact>[];
    final ownedList = owned.value ?? const <Artifact>[];

    return Scaffold(
      body: SafeArea(
        child: DefaultTabController(
          length: 2,
          child: NestedScrollView(
            headerSliverBuilder: (context, innerBoxIsScrolled) => [
              SliverAppBar(
                floating: true,
                expandedHeight: 400.0,
                backgroundColor: Colors.white,
                elevation: 0,
                flexibleSpace: FlexibleSpaceBar(
                  background: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(l10n.profileGreeting(firstName), style: AppText.titleXL()),
                            GestureDetector(
                              onTap: () => showLogoutModal(context, ref),
                              child: Icon(
                                Icons.logout,
                                color: Colors.grey[500],
                                semanticLabel: l10n.logoutTitle,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(l10n.profileSubtitle, style: AppText.bodyMG()),
                        const SizedBox(height: 32),
                        _Stats(favorites: favoriteList.length, models: ownedList.length),
                        const SizedBox(height: 32),
                        Row(
                          children: [
                            Expanded(
                              child: AppButton(
                                onPressed: () => showComingSoonModal(context),
                                child: Text(l10n.addModel, style: AppText.bodySW()),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: AppButton(
                                onPressed: () => showComingSoonModal(context),
                                child: Text(l10n.createSpace, style: AppText.bodySW()),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SliverPersistentHeader(
                pinned: true,
                delegate: _StickyTabBarDelegate(
                  tabBar: TabBar(
                    tabs: [
                      Tab(icon: Icon(Icons.star)),
                      Tab(icon: Icon(Icons.window)),
                    ],
                  ),
                ),
              ),
            ],
            body: TabBarView(
              children: [
                _ArtifactGrid(artifacts: favoriteList, failed: favorites.hasError),
                _ArtifactGrid(artifacts: ownedList, failed: owned.hasError),
              ],
            ),
          ),
        ),
      ),
    );
  }

  bool _isPending(AsyncValue<Object?> value) => value.isLoading && !value.hasValue;
}

class _Stats extends StatelessWidget {
  const _Stats({required this.favorites, required this.models});

  final int favorites;
  final int models;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0x11000000)),
        borderRadius: const BorderRadius.all(Radius.circular(10.0)),
      ),
      padding: const EdgeInsets.symmetric(vertical: 16.0),
      child: Row(
        children: [
          Expanded(
            child: Container(
              decoration: const BoxDecoration(
                border: Border(right: BorderSide(color: Color(0x22000000))),
              ),
              child: _Stat(value: favorites, label: context.l10n.statFavorites),
            ),
          ),
          Expanded(
            child: _Stat(value: models, label: context.l10n.statModels),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text('$value', style: AppText.bodyM()),
        const SizedBox(height: 8),
        Text(label, style: AppText.bodyM()),
      ],
    );
  }
}

class _ArtifactGrid extends StatelessWidget {
  const _ArtifactGrid({required this.artifacts, required this.failed});

  final bool failed;

  final List<Artifact> artifacts;

  @override
  Widget build(BuildContext context) {
    if (artifacts.isEmpty) return _EmptyState(failed: failed);

    return GridView.builder(
      physics: const ClampingScrollPhysics(),
      padding: EdgeInsets.zero,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 2,
        mainAxisSpacing: 2,
      ),
      itemCount: artifacts.length,
      itemBuilder: (context, index) => GestureDetector(
        onTap: () => context.pushArtifact(artifacts[index].id),
        child: ArtifactThumbnail(artifact: artifacts[index]),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.failed});

  final bool failed;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.view_in_ar_outlined, size: 80, color: Colors.grey[400]),
          const SizedBox(height: 24),
          Text(
            failed ? context.l10n.profileError : context.l10n.profileEmptyTitle,
            style: AppText.bodyM(),
          ),
          const SizedBox(height: 12),
          Text(
            failed ? '' : context.l10n.profileEmptySubtitle,
            style: AppText.bodyS().copyWith(fontSize: 12, color: Colors.grey[600]),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _StickyTabBarDelegate extends SliverPersistentHeaderDelegate {
  const _StickyTabBarDelegate({required this.tabBar});

  final TabBar tabBar;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) =>
      Container(color: Colors.white, child: tabBar);

  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  double get minExtent => tabBar.preferredSize.height;

  @override
  bool shouldRebuild(_StickyTabBarDelegate oldDelegate) => false;
}
