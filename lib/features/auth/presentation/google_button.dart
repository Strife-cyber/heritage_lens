import 'package:heritage_lens/core/l10n/l10n.dart';
import 'package:heritage_lens/core/theme/app_text_styles.dart';
import 'package:material_ui/material_ui.dart';

class GoogleButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final EdgeInsetsGeometry? padding;

  const GoogleButton({super.key, this.padding, required this.onPressed});

  static const Color _black = Colors.black;
  static const Color _white = Colors.white;
  static const Color _pressedOverlay = Color(0x1A000000);

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          return _white;
        }),

        foregroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) return Colors.grey;
          return _black;
        }),

        side: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return BorderSide(color: Colors.grey.shade300);
          }
          return const BorderSide(color: _black, width: 1.2);
        }),

        overlayColor: WidgetStateProperty.all(_pressedOverlay),
        elevation: WidgetStateProperty.all(0),

        shape: WidgetStateProperty.all(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        ),

        minimumSize: WidgetStateProperty.all(const Size(double.infinity, 56)),
        padding: WidgetStateProperty.all(
          padding ?? const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        mainAxisSize: MainAxisSize.max,
        children: [
          Image.asset('assets/icons/google_logo.png', height: 24, width: 24),

          Text(context.l10n.googleButton, style: AppText.button(color: _black)),

          const SizedBox(width: 16),
        ],
      ),
    );
  }
}
