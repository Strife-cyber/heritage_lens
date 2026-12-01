import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class AppRoutes {
  const AppRoutes._();

  static const splash = AppRoute('splash', '/');
  static const login = AppRoute('login', '/login');
  static const register = AppRoute('register', '/register');
  static const discover = AppRoute('discover', '/discover');
  static const spaces = AppRoute('spaces', '/spaces');
  static const profile = AppRoute('profile', '/profile');
  static const artifact = AppRoute('artifact', '/artifacts/:id');

  static const ar = AppRoute('ar', '/artifacts/:id/ar');

  static const artifactIdParam = 'id';

  static const protectedPaths = {'/profile'};
  static const guestOnlyPaths = {'/login', '/register'};
}

class AppRoute {
  const AppRoute(this.name, this.path);

  final String name;
  final String path;
}

extension AppNavigation on BuildContext {
  void goToDiscover() => goNamed(AppRoutes.discover.name);

  void goToProfile() => goNamed(AppRoutes.profile.name);

  void goToLogin() => goNamed(AppRoutes.login.name);

  void goToRegister() => goNamed(AppRoutes.register.name);

  void pushLogin() => pushNamed(AppRoutes.login.name);

  void pushArtifact(String id) =>
      pushNamed(AppRoutes.artifact.name, pathParameters: {AppRoutes.artifactIdParam: id});

  void pushAr(String id) =>
      pushNamed(AppRoutes.ar.name, pathParameters: {AppRoutes.artifactIdParam: id});

  void popOrGoToDiscover() => canPop() ? pop() : goToDiscover();
}
