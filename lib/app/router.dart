import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:heritage_lens/app/not_found_screen.dart';
import 'package:heritage_lens/core/analytics/analytics.dart';
import 'package:heritage_lens/core/navigation/app_routes.dart';
import 'package:heritage_lens/features/ar/presentation/ar_screen.dart';
import 'package:heritage_lens/features/auth/application/auth_providers.dart';
import 'package:heritage_lens/features/auth/presentation/login_screen.dart';
import 'package:heritage_lens/features/auth/presentation/register_screen.dart';
import 'package:heritage_lens/features/details/presentation/details_screen.dart';
import 'package:heritage_lens/features/discover/presentation/discover_screen.dart';
import 'package:heritage_lens/features/home/presentation/home_shell.dart';
import 'package:heritage_lens/features/profile/presentation/profile_screen.dart';
import 'package:heritage_lens/features/spaces/presentation/spaces_screen.dart';
import 'package:heritage_lens/features/splash/presentation/splash_screen.dart';
import 'package:material_ui/material_ui.dart';

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

final routerProvider = Provider<GoRouter>((ref) {
  final auth = ref.watch(authServiceProvider);
  final authRefresh = _AuthRefresh(auth.authChanges);
  ref.onDispose(authRefresh.dispose);

  final router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: AppRoutes.splash.path,
    refreshListenable: authRefresh,
    errorBuilder: (context, state) => const NotFoundScreen(),
    redirect: (context, state) {
      final signedIn = auth.currentUser != null;
      final path = state.matchedLocation;

      if (!signedIn && AppRoutes.protectedPaths.contains(path)) {
        return AppRoutes.login.path;
      }
      if (signedIn && AppRoutes.guestOnlyPaths.contains(path)) {
        return AppRoutes.profile.path;
      }
      return null;
    },
    routes: [
      GoRoute(
        name: AppRoutes.splash.name,
        path: AppRoutes.splash.path,
        pageBuilder: (context, state) => _fadePage(state, const SplashScreen()),
      ),
      GoRoute(
        name: AppRoutes.login.name,
        path: AppRoutes.login.path,
        pageBuilder: (context, state) => _fadePage(state, const LoginScreen()),
      ),
      GoRoute(
        name: AppRoutes.register.name,
        path: AppRoutes.register.path,
        pageBuilder: (context, state) => _fadePage(state, const RegisterScreen()),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => HomeShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                name: AppRoutes.discover.name,
                path: AppRoutes.discover.path,
                pageBuilder: (context, state) => _instantPage(state, const DiscoverScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                name: AppRoutes.spaces.name,
                path: AppRoutes.spaces.path,
                pageBuilder: (context, state) => _instantPage(state, const SpacesScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                name: AppRoutes.profile.name,
                path: AppRoutes.profile.path,
                pageBuilder: (context, state) => _instantPage(state, const ProfileScreen()),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        name: AppRoutes.artifact.name,
        path: AppRoutes.artifact.path,
        pageBuilder: (context, state) => _slidePage(
          state,
          DetailsScreen(artifactId: state.pathParameters[AppRoutes.artifactIdParam]!),
        ),
      ),
      GoRoute(
        name: AppRoutes.ar.name,
        path: AppRoutes.ar.path,
        pageBuilder: (context, state) => _fadePage(
          state,
          ArScreen(artifactId: state.pathParameters[AppRoutes.artifactIdParam]!),
        ),
      ),
    ],
  );

  // Listening to the router, not to a navigator, also catches tab switches.
  final analytics = ref.watch(analyticsProvider);
  String? screen;
  router.routerDelegate.addListener(() {
    final matches = router.routerDelegate.currentConfiguration;
    if (matches.isEmpty) return;
    final name = matches.last.route.name;
    if (name == null || name == screen) return;
    screen = name;
    analytics.screen(name);
  });

  ref.onDispose(router.dispose);
  return router;
});

class _AuthRefresh extends ChangeNotifier {
  _AuthRefresh(Stream<User?> changes) {
    _subscription = changes.listen((_) => notifyListeners());
  }

  late final StreamSubscription<User?> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

CustomTransitionPage<void> _fadePage(GoRouterState state, Widget child) =>
    CustomTransitionPage<void>(
      key: state.pageKey,
      child: child,
      transitionDuration: const Duration(milliseconds: 350),
      transitionsBuilder: (context, animation, secondaryAnimation, child) => FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
        child: child,
      ),
    );

CustomTransitionPage<void> _slidePage(GoRouterState state, Widget child) =>
    CustomTransitionPage<void>(
      key: state.pageKey,
      child: child,
      transitionDuration: const Duration(milliseconds: 320),
      reverseTransitionDuration: const Duration(milliseconds: 260),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(begin: const Offset(0.08, 0), end: Offset.zero).animate(curved),
            child: child,
          ),
        );
      },
    );

NoTransitionPage<void> _instantPage(GoRouterState state, Widget child) =>
    NoTransitionPage<void>(key: state.pageKey, child: child);
