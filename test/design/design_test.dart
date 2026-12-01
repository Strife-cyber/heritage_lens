// Compares the screens with renders of the original design (goldens/ were
// produced by the original app). A failure means the design changed: check with
// the designer before running `flutter test --update-goldens`.
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:heritage_lens/core/l10n/l10n.dart';
import 'package:heritage_lens/core/theme/app_theme.dart';
import 'package:heritage_lens/core/widgets/app_toast.dart';
import 'package:heritage_lens/core/widgets/coming_soon_modal.dart';
import 'package:heritage_lens/features/ar/presentation/ar_not_compatible.dart';
import 'package:heritage_lens/features/artifacts/application/artifact_providers.dart';
import 'package:heritage_lens/features/artifacts/application/comment_providers.dart';
import 'package:heritage_lens/features/artifacts/application/engagement_providers.dart';
import 'package:heritage_lens/features/artifacts/application/model_providers.dart';
import 'package:heritage_lens/features/artifacts/domain/artifact.dart';
import 'package:heritage_lens/features/artifacts/domain/comment.dart';
import 'package:heritage_lens/features/auth/application/auth_providers.dart';
import 'package:heritage_lens/features/auth/data/auth_service.dart';
import 'package:heritage_lens/features/auth/presentation/login_screen.dart';
import 'package:heritage_lens/features/auth/presentation/logout_modal.dart';
import 'package:heritage_lens/features/auth/presentation/register_screen.dart';
import 'package:heritage_lens/features/details/presentation/details_screen.dart';
import 'package:heritage_lens/features/discover/presentation/discover_screen.dart';
import 'package:heritage_lens/features/home/presentation/home_shell.dart';
import 'package:heritage_lens/features/profile/presentation/profile_screen.dart';
import 'package:heritage_lens/features/spaces/presentation/spaces_screen.dart';
import 'package:material_ui/material_ui.dart';

class _User implements User {
  @override
  String get uid => 'u1';
  @override
  String? get displayName => 'Ada Lovelace';
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Auth implements AuthService {
  @override
  User? get currentUser => _User();
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _artifact = Artifact(
  id: 'a',
  ownerId: 'u1',
  title: 'Masque Fang',
  summary: 'Un masque rituel en bois, porté lors des cérémonies.',
  category: 'Rituel',
  era: 'Ancien',
  origin: 'Cameroun',
  likeCount: 12,
  commentCount: 1,
);

const _second = Artifact(
  id: 'b',
  ownerId: 'u1',
  title: 'Tambour parlant',
  summary: 'Il portait les messages entre les villages.',
  category: 'Musique',
  era: 'Moderne',
  origin: 'Ghana',
);

Future<void> _loadFonts() async {
  final sdk = Platform.environment['FLUTTER_ROOT']!;
  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final file in files) {
      loader.addFont(File(file).readAsBytes().then(ByteData.sublistView));
    }
    await loader.load();
  }

  final material = '$sdk/bin/cache/artifacts/material_fonts';
  await load('MaterialIcons', ['$material/MaterialIcons-Regular.otf']);
  await load('Roboto', ['$material/Roboto-Regular.ttf', '$material/Roboto-Medium.ttf']);
}

extension on BuildContext {
  /// A context inside the first [Form] below this one.
  BuildContext findDescendantFormContext() {
    BuildContext? found;
    void visit(Element element) {
      if (found != null) return;
      if (element.widget is TextFormField) {
        found = element;
        return;
      }
      element.visitChildren(visit);
    }

    visitChildElements(visit);
    return found!;
  }
}

void main() {
  setUpAll(_loadFonts);

  Future<void> shoot(
    WidgetTester tester,
    String name,
    Widget home, {
    void Function(BuildContext context, WidgetRef ref)? open,
  }) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    late BuildContext context;
    late WidgetRef widgetRef;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authServiceProvider.overrideWithValue(_Auth()),
          currentUserProvider.overrideWith((ref) => Stream.value(_User())),
          latestArtifactsProvider.overrideWith((ref) => [_artifact, _second]),
          favoriteArtifactsProvider.overrideWith((ref) => [_artifact]),
          ownedArtifactsProvider.overrideWith((ref) => [_artifact, _second]),
          artifactProvider.overrideWith((ref, id) => Stream.value(_artifact)),
          artifactTextProvider.overrideWith((ref, key) => Stream.value(null)),
          artifactAssetsProvider.overrideWith((ref, id) => Stream.value(const [])),
          isLikedProvider.overrideWith((ref, id) => Stream.value(true)),
          favoriteIdsProvider.overrideWith((ref) => Stream.value({'a'})),
          commentsProvider.overrideWith((ref, id) => Stream.value(const <Comment>[])),
          modelSourceProvider.overrideWith((ref, id) => null),
          ...extraOverrides(),
        ],
        child: app(
          Consumer(
            builder: (c, ref, _) {
              context = c;
              widgetRef = ref;
              return home;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    if (open != null) {
      open(context, widgetRef);
      await tester.pumpAndSettle();
    }
    // Asset images and SVGs decode outside the fake clock.
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(() async {
        for (final element in find.byType(Image).evaluate()) {
          await precacheImage((element.widget as Image).image, element);
        }
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await tester.pumpAndSettle();
    }
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));
  }

  const scaffold = Scaffold();
  final screens = <String, Widget>{
    'login': const LoginScreen(),
    'register': const RegisterScreen(),
    'discover': const DiscoverScreen(),
    'details': const DetailsScreen(artifactId: 'a'),
    'profile': const ProfileScreen(),
    'spaces': const SpacesScreen(),
  };
  for (final entry in screens.entries) {
    testWidgets(entry.key, (tester) => shoot(tester, entry.key, entry.value));
  }
  testWidgets(
    'coming soon',
    (tester) => shoot(tester, 'coming_soon', scaffold, open: (c, _) => showComingSoonModal(c)),
  );
  testWidgets(
    'logout',
    (tester) => shoot(tester, 'logout', scaffold, open: (c, ref) => showLogoutModal(c, ref)),
  );
  testWidgets(
    'ar instructions',
    (tester) => shoot(
      tester,
      'ar_instructions',
      scaffold,
      open: (c, _) => arNotCompatibleModal(c, (_) async {}),
    ),
  );
  testWidgets(
    'snackbar',
    (tester) => shoot(
      tester,
      'snackbar',
      scaffold,
      open: (c, _) =>
          ScaffoldMessenger.of(c).showSnackBar(const SnackBar(content: Text('Commentaire ajouté'))),
    ),
  );
  testWidgets(
    'toast',
    (tester) => shoot(
      tester,
      'toast',
      scaffold,
      open: (c, _) => AppToast.show(c, 'Connexion réussie', type: ToastType.success),
    ),
  );
  testWidgets(
    'login errors',
    (tester) => shoot(
      tester,
      'login_errors',
      const LoginScreen(),
      open: (c, _) => Form.of(c.findDescendantFormContext()).validate(),
    ),
  );
  testWidgets('navigation bar', (tester) {
    final router = GoRouter(
      initialLocation: '/0',
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (context, state, shell) => HomeShell(navigationShell: shell),
          branches: [
            for (var i = 0; i < 3; i++)
              StatefulShellBranch(
                routes: [GoRoute(path: '/$i', builder: (_, _) => const SizedBox.expand())],
              ),
          ],
        ),
      ],
    );
    return shoot(tester, 'navigation_bar', Router.withConfig(config: router));
  });
}

List<Never> extraOverrides() => const [];

Widget app(Widget home) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: AppTheme.light,
  locale: const Locale('fr'),
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: appLocalizationsDelegates,
  home: home,
);
