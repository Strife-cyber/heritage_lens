import 'package:material_ui/material_ui.dart';

enum ToastType { info, success, error }

class AppToast extends StatelessWidget {
  const AppToast({super.key, required this.message, this.type = ToastType.info});

  final String message;
  final ToastType type;

  static const Color _black = Colors.black;
  static const Color _white = Colors.white;
  static const Color _grey = Color(0xFF909090);

  static void show(BuildContext context, String message, {ToastType type = ToastType.info}) {
    showOn(ScaffoldMessenger.of(context), message, type: type);
  }

  static void showOn(
    ScaffoldMessengerState messenger,
    String message, {
    ToastType type = ToastType.info,
  }) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 4),
          margin: const EdgeInsets.all(16),
          content: AppToast(message: message, type: type),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final (borderColor, borderWidth, icon, iconColor) = switch (type) {
      ToastType.error => (_black, 2.0, Icons.error_outline, _black),
      ToastType.success => (_black, 1.0, Icons.check_circle_outline, _black),
      ToastType.info => (_grey, 1.0, Icons.info_outline, _grey),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: _white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor, width: borderWidth),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: iconColor, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: _black, fontSize: 14, fontWeight: FontWeight.w500),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () => ScaffoldMessenger.of(context).hideCurrentSnackBar(),
            child: const Icon(Icons.close, color: _grey, size: 18),
          ),
        ],
      ),
    );
  }
}
