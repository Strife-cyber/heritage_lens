import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:heritage_lens/core/l10n/l10n.dart';
import 'package:heritage_lens/core/theme/app_text_styles.dart';
import 'package:heritage_lens/core/widgets/app_toast.dart';
import 'package:heritage_lens/features/auth/application/auth_providers.dart';
import 'package:heritage_lens/features/auth/data/auth_service.dart';
import 'package:heritage_lens/features/auth/domain/auth_exception.dart';
import 'package:material_ui/material_ui.dart';

void showLogoutModal(BuildContext context, WidgetRef ref) {
  final messenger = ScaffoldMessenger.of(context);
  final auth = ref.read(authServiceProvider);
  final l10n = context.l10n;

  showDialog(
    context: context,
    barrierDismissible: true,
    builder: (BuildContext dialogContext) {
      return Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l10n.logoutTitle, style: AppText.titleM(), textAlign: TextAlign.center),
              const SizedBox(height: 12),
              Text(l10n.logoutMessage, style: AppText.bodyMG(), textAlign: TextAlign.center),
              const SizedBox(height: 24),
              Row(
                children: [
                  ElevatedButton(
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    style: _buttonStyle,
                    child: Text(
                      l10n.actionCancel,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                    ),
                  ),
                  const SizedBox(width: 16),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.of(dialogContext).pop();
                      _signOut(messenger, auth, l10n);
                    },
                    style: _buttonStyle,
                    child: Text(
                      l10n.actionOk,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}

final ButtonStyle _buttonStyle = ElevatedButton.styleFrom(
  backgroundColor: Colors.black,
  foregroundColor: Colors.white,
  padding: const EdgeInsets.symmetric(vertical: 16),
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
);

Future<void> _signOut(
  ScaffoldMessengerState messenger,
  AuthService auth,
  AppLocalizations l10n,
) async {
  try {
    await auth.signOut();
    AppToast.showOn(messenger, l10n.logoutSuccess, type: ToastType.success);
  } catch (error) {
    AppToast.showOn(messenger, AuthException.from(error).message(l10n), type: ToastType.error);
  }
}
