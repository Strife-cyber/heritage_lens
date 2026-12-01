import 'package:heritage_lens/core/l10n/l10n.dart';
import 'package:heritage_lens/core/theme/app_text_styles.dart';
import 'package:material_ui/material_ui.dart';

void showComingSoonModal(BuildContext context) {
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
              // Illustration
              SizedBox(
                key: const ValueKey('coming-soon'),
                width: 200,
                height: 200,
                child: Image.asset('assets/images/coming_soon.png', fit: BoxFit.contain),
              ),
              const SizedBox(height: 24),

              // Title
              Text(
                context.l10n.comingSoonTitle,
                style: AppText.titleM(),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),

              // Subtitle
              Text(
                context.l10n.comingSoonMessage,
                style: AppText.bodyMG(),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),

              // Daccord button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.black,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(
                    context.l10n.actionOk,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
