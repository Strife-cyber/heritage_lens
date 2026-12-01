import 'package:heritage_lens/core/l10n/l10n.dart';
import 'package:heritage_lens/core/theme/app_text_styles.dart';
import 'package:heritage_lens/core/widgets/app_button.dart';
import 'package:heritage_lens/core/widgets/app_text_field.dart';
import 'package:heritage_lens/core/widgets/coming_soon_modal.dart';
import 'package:material_ui/material_ui.dart';

class SpacesScreen extends StatefulWidget {
  const SpacesScreen({super.key});

  @override
  State<SpacesScreen> createState() => _SpacesScreenState();
}

class _SpacesScreenState extends State<SpacesScreen> {
  final _link = TextEditingController();

  @override
  void dispose() {
    _link.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: ListView(
            children: [
              Text(l10n.spacesTitle, style: AppText.titleXL()),
              const SizedBox(height: 4),
              Text(l10n.spacesSubtitle, style: AppText.bodyMG()),
              const SizedBox(height: 64),
              Text(l10n.spacesLinkLabel, style: AppText.bodyS()),
              const SizedBox(height: 16),
              AppTextField(placeholder: l10n.spacesLinkHint, controller: _link),
              const SizedBox(height: 24),
              Align(
                alignment: Alignment.centerLeft,
                child: AppButton(
                  onPressed: () => showComingSoonModal(context),
                  child: Text(l10n.spacesJoin),
                ),
              ),
              const SizedBox(height: 64),
              Text(l10n.spacesExplainerTitle, style: AppText.titleM()),
              const SizedBox(height: 24),
              Text(l10n.spacesExplainer, style: AppText.bodyMG()),
            ],
          ),
        ),
      ),
    );
  }
}
