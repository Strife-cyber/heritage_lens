import 'package:cloud_firestore/cloud_firestore.dart';

class Artifact {
  const Artifact({
    required this.id,
    required this.ownerId,
    required this.title,
    required this.summary,
    required this.category,
    required this.era,
    required this.origin,
    this.defaultLanguage = 'fr',
    this.thumbnailPath,
    this.likeCount = 0,
    this.commentCount = 0,
    this.createdAt,
  });

  factory Artifact.fromJson(String id, Map<String, dynamic> json) => Artifact(
    id: id,
    ownerId: json['ownerId'] as String? ?? '',
    title: json['title'] as String? ?? '',
    summary: json['summary'] as String? ?? '',
    category: json['category'] as String? ?? '',
    era: json['era'] as String? ?? '',
    origin: json['origin'] as String? ?? '',
    defaultLanguage: json['defaultLanguage'] as String? ?? 'fr',
    thumbnailPath: json['thumbnailPath'] as String?,
    likeCount: (json['likeCount'] as num?)?.toInt() ?? 0,
    commentCount: (json['commentCount'] as num?)?.toInt() ?? 0,
    createdAt: (json['createdAt'] as Timestamp?)?.toDate(),
  );

  final String id;
  final String ownerId;
  final String title;
  final String summary;
  final String category;
  final String era;
  final String origin;
  final String defaultLanguage;
  final String? thumbnailPath;
  final int likeCount;
  final int commentCount;
  final DateTime? createdAt;

  Map<String, dynamic> toJson() => {
    'ownerId': ownerId,
    'title': title,
    'summary': summary,
    'category': category,
    'era': era,
    'origin': origin,
    'defaultLanguage': defaultLanguage,
    'thumbnailPath': thumbnailPath,
  };
}
