import 'dart:ui';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:heritage_lens/core/l10n/l10n.dart';
import 'package:heritage_lens/features/artifacts/data/artifact_repository.dart';
import 'package:heritage_lens/features/artifacts/domain/artifact.dart';
import 'package:heritage_lens/features/auth/domain/auth_exception.dart';
import 'package:heritage_lens/features/auth/domain/auth_validators.dart';
import 'package:heritage_lens/features/discover/domain/artifact_filter.dart';

Artifact _artifact(String id, {String title = '', String category = '', DateTime? createdAt}) =>
    Artifact(
      id: id,
      ownerId: 'o',
      title: title,
      summary: '',
      category: category,
      era: 'Ancien',
      origin: '',
      createdAt: createdAt,
    );

void main() {
  final fr = lookupAppLocalizations(const Locale('fr'));
  final en = lookupAppLocalizations(const Locale('en'));

  group('AuthValidators', () {
    final validators = AuthValidators(fr);

    test('email', () {
      expect(validators.email(null), fr.validationEmailRequired);
      expect(validators.email('nope'), fr.validationEmailInvalid);
      expect(validators.email('${'a' * 300}@b.com'), fr.validationEmailInvalid);
      expect(validators.email(' john.doe@gmail.com '), isNull);
    });

    test('password', () {
      expect(validators.password('   '), fr.validationPasswordRequired);
      expect(validators.password('1234567'), fr.validationPasswordShort);
      expect(validators.password('12345678'), isNull);
    });

    test('username', () {
      expect(validators.username(' '), fr.validationUsernameRequired);
      expect(validators.username('Ada'), isNull);
    });
  });

  test('auth errors map to a localized message', () {
    final wrong = AuthException.from(FirebaseAuthException(code: 'wrong-password'));
    final canceled = AuthException.from(
      const GoogleSignInException(code: GoogleSignInExceptionCode.canceled),
    );

    expect(wrong.message(fr), 'E-mail ou mot de passe incorrect');
    expect(wrong.message(en), 'Wrong email or password');
    expect(canceled.failure, AuthFailure.googleCanceled);
    expect(AuthException.from(StateError('x')).failure, AuthFailure.unknown);
    expect(AuthException.from(wrong), same(wrong));
  });

  group('artifact filtering', () {
    final all = [
      _artifact('1', title: 'Masque Fang', category: 'Rituel'),
      _artifact('2', title: 'Tambour', category: 'Musique'),
    ];

    test('searches without case and filters by category or era', () {
      expect(filterArtifacts(all, query: ' fang ').single.id, '1');
      expect(filterArtifacts(all, category: 'Musique').single.id, '2');
      expect(filterArtifacts(all, category: 'Ancien'), hasLength(2));
      expect(filterArtifacts(all, query: 'fang', category: 'Musique'), isEmpty);
    });

    test('offers each category and era once', () {
      expect(categoriesOf(all), ['Rituel', 'Ancien', 'Musique']);
    });
  });

  test('artifacts are shown newest first, undated ones last', () {
    final sorted = ArtifactRepository.newestFirst([
      _artifact('undated'),
      _artifact('old', createdAt: DateTime(2020)),
      _artifact('new', createdAt: DateTime(2026)),
    ]);

    expect(sorted.map((a) => a.id), ['new', 'old', 'undated']);
  });
}
