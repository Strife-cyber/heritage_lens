import 'package:flutter_svg/flutter_svg.dart';
import 'package:heritage_lens/core/l10n/l10n.dart';
import 'package:heritage_lens/core/theme/app_text_styles.dart';
import 'package:material_ui/material_ui.dart';

/// Tells the user how to see the model in AR with the printed logo.
/// [moveToArView] receives the dialog's context.
void arNotCompatibleModal(BuildContext context, void Function(BuildContext) moveToArView) {
  showDialog(
    context: context,
    barrierDismissible: true,
    builder: (BuildContext dialogContext) {
      return Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Align(
                alignment: Alignment.topRight,
                child: GestureDetector(
                  onTap: () => Navigator.of(dialogContext).pop(),
                  child: const Icon(Icons.close, size: 24),
                ),
              ),
              const SizedBox(height: 8),

              // Title
              Text(context.l10n.arGreeting, style: AppText.titleM(), textAlign: TextAlign.center),
              const SizedBox(height: 12),

              // Subtitle
              Text(
                context.l10n.arUnsupported,
                style: AppText.bodySNB().copyWith(color: Colors.grey[700]),
              ),
              const SizedBox(height: 8),

              // Subtitle
              Text(
                context.l10n.arInstructions,
                style: AppText.bodySNB().copyWith(color: Colors.grey[700]),
              ),
              const SizedBox(height: 8),

              Text(
                context.l10n.arHereIsLogo,
                style: AppText.bodySNB().copyWith(color: Colors.grey[700]),
              ),
              const SizedBox(height: 8),

              // Illustration
              Align(
                alignment: Alignment.center,
                child: SizedBox(
                  key: const ValueKey('full-logo'),
                  width: 200,
                  height: 200,
                  child: SvgPicture.asset('assets/images/logo_black.svg', fit: BoxFit.contain),
                ),
              ),
              const SizedBox(height: 24),

              // D'accord button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => moveToArView(dialogContext),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.black,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(context.l10n.actionAgree, style: AppText.button()),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
