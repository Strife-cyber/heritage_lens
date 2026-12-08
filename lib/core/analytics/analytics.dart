import 'dart:async';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Usage statistics. Events never carry personal data: no names, emails, user
/// ids or anything the user typed.
class Analytics {
  /// Records nothing, as in tests.
  const Analytics();

  void screen(String name) {}

  void event(String name, [Map<String, Object> parameters = const {}]) {}
}

class FirebaseAppAnalytics extends Analytics {
  FirebaseAppAnalytics([FirebaseAnalytics? analytics])
    : _analytics = analytics ?? FirebaseAnalytics.instance;

  final FirebaseAnalytics _analytics;

  @override
  void screen(String name) => _send(_analytics.logScreenView(screenName: name));

  @override
  void event(String name, [Map<String, Object> parameters = const {}]) =>
      _send(_analytics.logEvent(name: name, parameters: parameters.isEmpty ? null : parameters));

  /// Statistics are never worth an error the user could notice.
  void _send(Future<void> call) => unawaited(call.catchError((Object _) {}));
}

final analyticsProvider = Provider<Analytics>((ref) => const Analytics());
