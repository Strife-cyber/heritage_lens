import 'package:flutter_test/flutter_test.dart';
import 'package:heritage_lens/core/config/env.dart';
import 'package:material_ui/material_ui.dart';

import '../support/harness.dart';

void main() {
  testWidgets('the splash leads to the artifact feed', (tester) async {
    final backend = Backend();
    await backend.addArtifact('a', title: 'Masque Fang');

    await tester.pumpApp(backend);

    expect(find.text('HeritageLens'), findsOneWidget);
    expect(find.text('Masque Fang'), findsOneWidget);
  });

  testWidgets('a guest is sent to sign in before seeing the profile', (tester) async {
    await tester.pumpApp(Backend());

    await tester.tap(find.byIcon(Icons.person_outline));
    await tester.pumpAndSettle();

    expect(find.text('Se Connecter'), findsOneWidget);
    expect(find.text('Veuillez vous connecter'), findsOneWidget);
  });

  testWidgets('a signed in user sees their profile', (tester) async {
    await tester.pumpApp(Backend(user: testUser()));

    await tester.tap(find.byIcon(Icons.person_outline));
    await tester.pumpAndSettle();

    expect(find.text('Bonjour Ada'), findsOneWidget);
    expect(find.text('Aucun modèle trouvé'), findsOneWidget);
  });

  testWidgets('AR stays "coming soon" when the build has no license key', (tester) async {
    final backend = Backend();
    await backend.addArtifact('a', title: 'Masque Fang');
    await tester.pumpApp(backend, env: const Env(vuforiaLicenseKey: ''));

    await tester.tap(find.text('Masque Fang'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Voir en RA'));
    await tester.pumpAndSettle();

    expect(find.text("C'est Pour Bientôt !"), findsOneWidget);
  });

  testWidgets('analytics follows pushed screens and tab switches', (tester) async {
    final backend = Backend();
    await backend.addArtifact('a', title: 'Masque Fang');
    await tester.pumpApp(backend);

    await tester.tap(find.text('Masque Fang'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.view_in_ar_outlined));
    await tester.pumpAndSettle();

    expect(backend.analytics.screens, ['splash', 'discover', 'artifact', 'discover', 'spaces']);
    expect(backend.analytics.events, ['artifact_view']);
  });
}
