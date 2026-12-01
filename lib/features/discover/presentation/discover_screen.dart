import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:heritage_lens/core/l10n/l10n.dart';
import 'package:heritage_lens/core/theme/app_text_styles.dart';
import 'package:heritage_lens/features/artifacts/application/artifact_providers.dart';
import 'package:heritage_lens/features/artifacts/domain/artifact.dart';
import 'package:heritage_lens/features/discover/domain/artifact_filter.dart';
import 'package:heritage_lens/features/discover/presentation/artifact_card.dart';
import 'package:material_ui/material_ui.dart';

class DiscoverScreen extends ConsumerStatefulWidget {
  const DiscoverScreen({super.key});

  @override
  ConsumerState<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends ConsumerState<DiscoverScreen> {
  final _search = TextEditingController();

  /// Null shows every category.
  String? _selectedCategory;

  @override
  void initState() {
    super.initState();
    _search.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(latestArtifactsProvider);

    if (state.isLoading && !state.hasValue) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final artifacts = state.value ?? const <Artifact>[];
    final filtered = filterArtifacts(artifacts, query: _search.text, category: _selectedCategory);

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => ref.refresh(latestArtifactsProvider.future),
          child: CustomScrollView(
            slivers: [
              SliverAppBar(
                floating: true,
                expandedHeight: 190.0,
                backgroundColor: Colors.white,
                elevation: 0,
                flexibleSpace: FlexibleSpaceBar(
                  background: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('HeritageLens', style: AppText.titleXL()),
                        Text(context.l10n.appTagline, style: AppText.bodyMG()),
                      ],
                    ),
                  ),
                ),
                bottom: PreferredSize(
                  preferredSize: const Size.fromHeight(60),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    child: TextFormField(
                      controller: _search,
                      decoration: InputDecoration(
                        hintText: context.l10n.searchHint,
                        suffixIcon: const Icon(Icons.search),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        filled: true,
                        fillColor: Colors.grey[100],
                      ),
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(context.l10n.discoverHeading, style: AppText.titleM()),
                      const SizedBox(height: 18),
                      SizedBox(
                        height: 40,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [_buildChip(null), ...categoriesOf(artifacts).map(_buildChip)],
                        ),
                      ),
                      const SizedBox(height: 18),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                sliver: filtered.isEmpty
                    ? SliverFillRemaining(
                        hasScrollBody: false,
                        child: _buildEmptyState(
                          // A failed load must not read as an empty catalogue.
                          state.hasError ? context.l10n.discoverError : context.l10n.discoverEmpty,
                        ),
                      )
                    : SliverList.builder(
                        itemCount: filtered.length,
                        itemBuilder: (context, index) => Padding(
                          padding: const EdgeInsets.only(bottom: 24),
                          child: ArtifactCard(
                            key: ValueKey(filtered[index].id),
                            artifact: filtered[index],
                          ),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChip(String? category) {
    final isSelected = _selectedCategory == category;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _selectedCategory = category),
      child: Container(
        margin: const EdgeInsets.only(right: 12),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? Colors.black : Colors.grey[100],
          borderRadius: BorderRadius.circular(30),
        ),
        child: Text(
          category ?? context.l10n.categoryAll,
          style: AppText.bodySW().copyWith(color: isSelected ? Colors.white : Colors.black87),
        ),
      ),
    );
  }

  Widget _buildEmptyState(String message) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.history_edu, size: 80, color: Colors.grey[300]),
        const SizedBox(height: 16),
        Text(message, style: AppText.bodyM()),
      ],
    );
  }
}
