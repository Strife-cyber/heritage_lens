class ArtifactText {
  const ArtifactText({
    required this.language,
    required this.title,
    required this.description,
    this.didYouKnow = const [],
  });

  factory ArtifactText.fromJson(String language, Map<String, dynamic> json) => ArtifactText(
    language: language,
    title: json['title'] as String? ?? '',
    description: json['description'] as String? ?? '',
    didYouKnow: (json['didYouKnow'] as List?)?.cast<String>() ?? const [],
  );

  final String language;
  final String title;
  final String description;
  final List<String> didYouKnow;

  Map<String, dynamic> toJson() => {
    'title': title,
    'description': description,
    'didYouKnow': didYouKnow,
  };
}
