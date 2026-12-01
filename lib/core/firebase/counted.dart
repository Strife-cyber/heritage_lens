import 'package:cloud_firestore/cloud_firestore.dart';

/// Atomic "child doc + parent counter" operations (likes, favorites, ...).
extension CountedFirestore on FirebaseFirestore {
  /// Creates [child] with [childData] if it is missing (counter +1),
  /// otherwise deletes it (counter -1). Returns true if it now exists.
  Future<bool> toggleCounted(
    DocumentReference<Map<String, dynamic>> child,
    Map<String, dynamic> childData,
    DocumentReference<Map<String, dynamic>> parent,
    String counter,
  ) {
    return runTransaction((tx) async {
      final exists = (await tx.get(child)).exists;
      if (exists) {
        tx.delete(child);
      } else {
        tx.set(child, childData);
      }
      tx.update(parent, {counter: FieldValue.increment(exists ? -1 : 1)});
      return !exists;
    });
  }

  Future<void> addCounted(
    DocumentReference<Map<String, dynamic>> child,
    Map<String, dynamic> childData,
    DocumentReference<Map<String, dynamic>> parent,
    String counter,
  ) {
    final batch = this.batch()
      ..set(child, childData)
      ..update(parent, {counter: FieldValue.increment(1)});
    return batch.commit();
  }

  Future<void> removeCounted(
    DocumentReference<Map<String, dynamic>> child,
    DocumentReference<Map<String, dynamic>> parent,
    String counter,
  ) {
    final batch = this.batch()
      ..delete(child)
      ..update(parent, {counter: FieldValue.increment(-1)});
    return batch.commit();
  }
}
