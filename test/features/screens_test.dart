import 'package:flutter_test/flutter_test.dart';
import 'package:heritage_lens/features/ar/application/ar_providers.dart';
import 'package:heritage_lens/features/ar/presentation/ar_screen.dart';
import 'package:heritage_lens/features/artifacts/application/artifact_providers.dart';
import 'package:heritage_lens/features/artifacts/domain/artifact.dart';
import 'package:heritage_lens/features/auth/presentation/login_screen.dart';
import 'package:heritage_lens/features/auth/presentation/register_screen.dart';
import 'package:heritage_lens/features/details/presentation/comments_section.dart';
import 'package:heritage_lens/features/discover/presentation/discover_screen.dart';
import 'package:heritage_lens/features/spaces/presentation/spaces_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:target_ar/target_ar.dart';

import '../support/harness.dart';

Future<void> _submit(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label));
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('login explains what is missing', (tester) async {
    await tester.pumpScreen(const LoginScreen(), overrides: Backend().overrides());

    await _submit(tester, 'Soumettre');

    expect(find.text('Veuillez entrer une adresse e-mail'), findsOneWidget);
    expect(find.text('Veuillez entrer un mot de passe'), findsOneWidget);
  });

  testWidgets('registration requires a username', (tester) async {
    await tester.pumpScreen(const RegisterScreen(), overrides: Backend().overrides());

    await _submit(tester, 'Soumettre');

    expect(find.text("Veuillez entrer un nom d'utilisateur"), findsOneWidget);
  });

  testWidgets('screens are translated to English', (tester) async {
    await tester.pumpScreen(
      const LoginScreen(),
      overrides: Backend().overrides(),
      locale: const Locale('en'),
    );

    expect(find.text('Sign In'), findsOneWidget);
    expect(find.text('Se Connecter'), findsNothing);
  });

  testWidgets('English text fits a phone screen', (tester) async {
    for (final screen in const [RegisterScreen(), SpacesScreen()]) {
      await tester.pumpScreen(screen, overrides: Backend().overrides(), locale: const Locale('en'));
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('an empty feed and a failed one read differently', (tester) async {
    await tester.pumpScreen(const DiscoverScreen(), overrides: Backend().overrides());
    expect(find.text('Aucun trésor trouvé'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpScreen(
      const DiscoverScreen(),
      overrides: [
        ...Backend().overrides(),
        latestArtifactsProvider.overrideWith(
          (ref) => Future<List<Artifact>>.error(StateError('offline')),
        ),
      ],
    );
    expect(find.text('Impossible de charger les artéfacts'), findsOneWidget);
  });

  testWidgets('search narrows the feed', (tester) async {
    final backend = Backend();
    await backend.addArtifact('a', title: 'Masque');
    await backend.addArtifact('b', title: 'Tambour', category: 'Musique');
    await tester.pumpScreen(const DiscoverScreen(), overrides: backend.overrides());

    await tester.enterText(find.byType(TextFormField), 'tamb');
    await tester.pumpAndSettle();

    expect(find.text('Tambour'), findsOneWidget);
    expect(find.text('Masque'), findsNothing);
  });

  testWidgets('a double tap on send posts one comment', (tester) async {
    final backend = Backend(user: testUser());
    await backend.addArtifact('a');
    await tester.pumpScreen(
      const Scaffold(
        body: SingleChildScrollView(child: CommentsSection(artifactId: 'a')),
      ),
      overrides: backend.overrides(),
    );

    await tester.enterText(find.byType(TextField), 'Superbe');
    await tester.tap(find.text('Envoyer'));
    await tester.tap(find.text('Envoyer'));
    await tester.pumpAndSettle();

    final comments = await backend.firestore.collection('artifacts/a/comments').get();
    expect(comments.docs, hasLength(1));
  });

  testWidgets('AR explains a refused camera permission', (tester) async {
    await tester.pumpScreen(
      const ArScreen(artifactId: 'a'),
      overrides: [
        ...Backend().overrides(),
        arStarterProvider.overrideWithValue(
          () => Future<void>.error(const CameraPermissionDenied('denied')),
        ),
      ],
    );

    expect(
      find.text("L'accès à la caméra est nécessaire pour la réalité augmentée"),
      findsOneWidget,
    );
  });
}
