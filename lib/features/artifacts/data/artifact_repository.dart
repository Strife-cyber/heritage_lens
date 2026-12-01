import 'package:heritage_lens/core/firebase/app_firebase.dart';
import 'package:heritage_lens/core/firebase/firestore_collection.dart';
import 'package:heritage_lens/core/firebase/firestore_paths.dart';
import 'package:heritage_lens/features/artifacts/domain/artifact.dart';
import 'package:heritage_lens/features/artifacts/domain/artifact_asset.dart';
import 'package:heritage_lens/features/artifacts/domain/artifact_text.dart';

class ArtifactRepository {
  ArtifactRepository(this._firebase);

  final AppFirebase _firebase;

  late final FirestoreCollection<Artifact> _artifacts = _firebase.collection(
    FirestorePaths.artifacts,
    fromJson: Artifact.fromJson,
    toJson: (artifact) => artifact.toJson(),
  );

  FirestoreCollection<ArtifactText> _texts(String artifactId) => _firebase.collection(
    FirestorePaths.texts(artifactId),
    fromJson: ArtifactText.fromJson,
    toJson: (text) => text.toJson(),
  );

  FirestoreCollection<ArtifactAsset> _assets(String artifactId) => _firebase.collection(
    FirestorePaths.assets(artifactId),
    fromJson: ArtifactAsset.fromJson,
    toJson: (asset) => asset.toJson(),
  );

  /// A page of artifacts, newest first. The sort is local: an `orderBy` in the
  /// query would hide documents that have no `createdAt` yet.
  Future<List<Artifact>> latest({int limit = 20}) async =>
      newestFirst((await _artifacts.page(limit: limit)).items);

  static List<Artifact> newestFirst(List<Artifact> artifacts) {
    final oldest = DateTime.fromMillisecondsSinceEpoch(0);
    return [...artifacts]..sort((a, b) => (b.createdAt ?? oldest).compareTo(a.createdAt ?? oldest));
  }

  Future<List<Artifact>> ownedBy(String uid, {int limit = 20}) async {
    final page = await _artifacts.page(
      queryBuilder: (query) => query.where('ownerId', isEqualTo: uid),
      limit: limit,
    );
    return page.items;
  }

  Future<List<Artifact>> getMany(Iterable<String> ids) async {
    final artifacts = await Future.wait(ids.map(_artifacts.get));
    return artifacts.whereType<Artifact>().toList();
  }

  Stream<Artifact?> watch(String id) => _artifacts.watch(id);

  Stream<ArtifactText?> watchText(String artifactId, String language) =>
      _texts(artifactId).watch(language);

  Stream<List<ArtifactAsset>> watchAssets(String artifactId) => _assets(artifactId).watchAll();
}
