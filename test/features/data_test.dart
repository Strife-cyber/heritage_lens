import 'package:flutter_test/flutter_test.dart';
import 'package:heritage_lens/features/artifacts/data/artifact_repository.dart';
import 'package:heritage_lens/features/artifacts/data/comment_repository.dart';
import 'package:heritage_lens/features/artifacts/data/engagement_repository.dart';

import '../support/harness.dart';

void main() {
  late Backend backend;

  setUp(() async {
    backend = Backend();
    await backend.addArtifact('a');
  });

  Future<Map<String, dynamic>> artifact() async =>
      (await backend.firestore.doc('artifacts/a').get()).data()!;

  test('liking twice leaves the artifact unliked and the counter at zero', () async {
    final engagement = EngagementRepository(backend.firebase);

    expect(await engagement.toggleLike('a', 'u1'), isTrue);
    expect((await artifact())['likeCount'], 1);
    expect(await engagement.toggleLike('a', 'u1'), isFalse);
    expect((await artifact())['likeCount'], 0);
  });

  test('favorites are added and removed', () async {
    final engagement = EngagementRepository(backend.firebase);

    await engagement.toggleFavorite('a', 'u1');
    expect(await engagement.watchFavoriteIds('u1').first, {'a'});
    await engagement.toggleFavorite('a', 'u1');
    expect(await engagement.watchFavoriteIds('u1').first, isEmpty);
  });

  test('a comment is stored and counted', () async {
    final comments = CommentRepository(backend.firebase);

    await comments.add('a', authorId: 'u1', authorName: 'Ada', text: 'Superbe');

    expect((await comments.watch('a').first).single.text, 'Superbe');
    expect((await artifact())['commentCount'], 1);
  });

  test('missing artifacts are skipped', () async {
    final found = await ArtifactRepository(backend.firebase).getMany(['a', 'gone']);

    expect(found.map((a) => a.id), ['a']);
  });
}
