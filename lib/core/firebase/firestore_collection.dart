import 'package:cloud_firestore/cloud_firestore.dart';

typedef FromJson<T> = T Function(String id, Map<String, dynamic> json);
typedef ToJson<T> = Map<String, dynamic> Function(T value);
typedef QueryBuilder = Query<Map<String, dynamic>> Function(Query<Map<String, dynamic>> query);

/// A page of results. [cursor] is passed as `after` to fetch the next page.
class Page<T> {
  const Page({required this.items, required this.cursor, required this.hasMore});

  final List<T> items;
  final DocumentSnapshot<Map<String, dynamic>>? cursor;
  final bool hasMore;
}

/// Typed access to one Firestore collection.
class FirestoreCollection<T> {
  FirestoreCollection(this.ref, {required this.fromJson, required this.toJson});

  final CollectionReference<Map<String, dynamic>> ref;
  final FromJson<T> fromJson;
  final ToJson<T> toJson;

  T _parse(DocumentSnapshot<Map<String, dynamic>> doc) => fromJson(doc.id, doc.data()!);

  Future<T?> get(String id) async {
    final doc = await ref.doc(id).get();
    return doc.exists ? _parse(doc) : null;
  }

  Stream<T?> watch(String id) => ref.doc(id).snapshots().map((d) => d.exists ? _parse(d) : null);

  Stream<List<T>> watchAll([QueryBuilder? queryBuilder]) =>
      (queryBuilder?.call(ref) ?? ref).snapshots().map((s) => s.docs.map(_parse).toList());

  Future<Page<T>> page({
    QueryBuilder? queryBuilder,
    DocumentSnapshot<Map<String, dynamic>>? after,
    int limit = 20,
  }) async {
    var query = queryBuilder?.call(ref) ?? ref;
    if (after != null) query = query.startAfterDocument(after);
    final snap = await query.limit(limit + 1).get();
    final hasMore = snap.docs.length > limit;
    final docs = hasMore ? snap.docs.take(limit).toList() : snap.docs;
    return Page(
      items: docs.map(_parse).toList(),
      cursor: docs.isEmpty ? after : docs.last,
      hasMore: hasMore,
    );
  }

  /// Creates a document with an auto id and returns that id.
  Future<String> add(T value, {Map<String, dynamic>? extra}) async {
    final doc = await ref.add({...toJson(value), ...?extra});
    return doc.id;
  }

  Future<void> set(String id, T value, {Map<String, dynamic>? extra}) =>
      ref.doc(id).set({...toJson(value), ...?extra});

  Future<void> update(String id, Map<String, dynamic> fields) => ref.doc(id).update(fields);

  Future<void> delete(String id) => ref.doc(id).delete();
}
