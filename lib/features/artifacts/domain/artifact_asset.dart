enum AssetKind {
  model,
  thumbnail,
  audio,
  video,
  other;

  static AssetKind parse(String? value) =>
      AssetKind.values.firstWhere((kind) => kind.name == value, orElse: () => AssetKind.other);
}

class ArtifactAsset {
  const ArtifactAsset({
    required this.id,
    required this.kind,
    required this.path,
    this.contentType,
    this.sizeBytes = 0,
    this.language,
  });

  factory ArtifactAsset.fromJson(String id, Map<String, dynamic> json) => ArtifactAsset(
    id: id,
    kind: AssetKind.parse(json['kind'] as String?),
    path: json['path'] as String? ?? '',
    contentType: json['contentType'] as String?,
    sizeBytes: (json['sizeBytes'] as num?)?.toInt() ?? 0,
    language: json['language'] as String?,
  );

  final String id;
  final AssetKind kind;
  final String path;
  final String? contentType;
  final int sizeBytes;
  final String? language;

  Map<String, dynamic> toJson() => {
    'kind': kind.name,
    'path': path,
    'contentType': contentType,
    'sizeBytes': sizeBytes,
    'language': language,
  };
}
