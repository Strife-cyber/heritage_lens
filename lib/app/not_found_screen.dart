import 'package:heritage_lens/core/l10n/l10n.dart';
import 'package:heritage_lens/core/navigation/app_routes.dart';
import 'package:heritage_lens/core/theme/app_text_styles.dart';
import 'package:heritage_lens/core/widgets/app_button.dart';
import 'package:material_ui/material_ui.dart';

class NotFoundScreen extends StatelessWidget {
  const NotFoundScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 34),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.history_edu, size: 80, color: Colors.grey[300]),
                const SizedBox(height: 16),
                Text(context.l10n.pageNotFoundTitle, style: AppText.titleL()),
                const SizedBox(height: 8),
                Text(
                  context.l10n.pageNotFoundMessage,
                  style: AppText.bodyMG(),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                AppButton(
                  onPressed: () => context.goToDiscover(),
                  child: Text(context.l10n.backHome),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
