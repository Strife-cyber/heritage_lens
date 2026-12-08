import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heritage_lens/app/app.dart';
import 'package:heritage_lens/core/analytics/analytics.dart';
import 'package:heritage_lens/core/config/env.dart';
import 'package:heritage_lens/core/firebase/app_firebase.dart';
import 'package:heritage_lens/core/l10n/l10n.dart';
import 'package:heritage_lens/core/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Firebase replaced by in-memory fakes.
class Backend {
  Backend({MockUser? user})
    : auth = MockFirebaseAuth(mockUser: user, signedIn: user != null),
      firestore = FakeFirebaseFirestore();

  final MockFirebaseAuth auth;
  final FakeFirebaseFirestore firestore;

  AppFirebase get firebase => AppFirebase(firestore: firestore, auth: auth);

  final analytics = RecordingAnalytics();

  List<Override> overrides({Env env = const Env()}) => [
    analyticsProvider.overrideWithValue(analytics),
    appFirebaseProvider.overrideWithValue(firebase),
    envProvider.overrideWithValue(env),
  ];

  Future<void> addArtifact(String id, {String title = 'Masque', String category = 'Rituel'}) =>
      firestore.doc('artifacts/$id').set({
        'ownerId': 'owner',
        'title': title,
        'summary': 'Résumé de $title',
        'category': category,
        'era': 'Ancien',
        'origin': 'Cameroun',
      });
}

class RecordingAnalytics extends Analytics {
  final screens = <String>[];
  final events = <String>[];

  @override
  void screen(String name) => screens.add(name);

  @override
  void event(String name, [Map<String, Object> parameters = const {}]) => events.add(name);
}

MockUser testUser() => MockUser(uid: 'u1', email: 'a@b.com', displayName: 'Ada Lovelace');

extension PumpHeritage on WidgetTester {
  /// A phone-sized window, so layouts are exercised as users see them.
  void usePhoneScreen() {
    view.physicalSize = const Size(1080, 2340);
    view.devicePixelRatio = 3;
    addTearDown(view.reset);
  }

  Future<void> pumpScreen(
    Widget screen, {
    List<Override> overrides = const [],
    Locale locale = const Locale('fr'),
  }) async {
    usePhoneScreen();
    await pumpWidget(
      ProviderScope(
        overrides: overrides,
        child: MaterialApp(
          theme: AppTheme.light,
          locale: locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: appLocalizationsDelegates,
          home: screen,
        ),
      ),
    );
    await pumpAndSettle();
  }

  /// The whole app, past the splash screen.
  Future<void> pumpApp(Backend backend, {Env env = const Env()}) async {
    usePhoneScreen();
    platformDispatcher.localesTestValue = const [Locale('fr')];
    addTearDown(platformDispatcher.clearLocalesTestValue);
    await pumpWidget(
      ProviderScope(
        overrides: backend.overrides(env: env),
        child: const HeritageLens(),
      ),
    );
    // The splash decodes the logo on a real thread before animating.
    for (var i = 0; i < 20 && find.text('HeritageLens').evaluate().isEmpty; i++) {
      await runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await pump(const Duration(seconds: 1));
    }
    await pumpAndSettle();
  }
}
