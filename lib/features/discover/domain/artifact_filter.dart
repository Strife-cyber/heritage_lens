import 'package:heritage_lens/features/artifacts/domain/artifact.dart';

/// The artifacts matching a search text and a category chip. A chip is either
/// a category or an era; null means all of them.
List<Artifact> filterArtifacts(List<Artifact> artifacts, {String query = '', String? category}) {
  final text = query.trim().toLowerCase();

  bool matches(Artifact artifact) {
    final matchesText =
        text.isEmpty ||
        artifact.title.toLowerCase().contains(text) ||
        artifact.summary.toLowerCase().contains(text) ||
        artifact.category.toLowerCase().contains(text);
    final matchesCategory =
        category == null || artifact.category == category || artifact.era == category;
    return matchesText && matchesCategory;
  }

  return artifacts.where(matches).toList();
}

/// The chip labels offered for [artifacts], without duplicates.
List<String> categoriesOf(List<Artifact> artifacts) => {
  for (final artifact in artifacts) ...[
    if (artifact.category.isNotEmpty) artifact.category,
    if (artifact.era.isNotEmpty) artifact.era,
  ],
}.toList();
