import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:heritage_lens/core/navigation/app_routes.dart';
import 'package:heritage_lens/features/auth/application/auth_providers.dart';
import 'package:material_ui/material_ui.dart';

User? requireSignedIn(BuildContext context, WidgetRef ref, String message) {
  final user = ref.read(authServiceProvider).currentUser;
  if (user != null) return user;

  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  context.pushLogin();
  return null;
}
