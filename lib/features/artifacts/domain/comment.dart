import 'package:cloud_firestore/cloud_firestore.dart';

class Comment {
  const Comment({
    required this.id,
    required this.authorId,
    required this.authorName,
    required this.text,
    this.createdAt,
  });

  factory Comment.fromJson(String id, Map<String, dynamic> json) => Comment(
    id: id,
    authorId: json['authorId'] as String? ?? '',
    authorName: json['authorName'] as String? ?? '',
    text: json['text'] as String? ?? '',
    createdAt: (json['createdAt'] as Timestamp?)?.toDate(),
  );

  final String id;
  final String authorId;
  final String authorName;
  final String text;
  final DateTime? createdAt;

  Map<String, dynamic> toJson() => {'authorId': authorId, 'authorName': authorName, 'text': text};
}
