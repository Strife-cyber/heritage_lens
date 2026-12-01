import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:heritage_lens/core/l10n/l10n.dart';
import 'package:heritage_lens/core/navigation/app_routes.dart';
import 'package:heritage_lens/features/auth/application/auth_providers.dart';
import 'package:material_ui/material_ui.dart';

const _profileBranch = 2;

class HomeShell extends ConsumerWidget {
  const HomeShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const _items = [Icons.home_outlined, Icons.view_in_ar_outlined, Icons.person_outline];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: Colors.grey[200],
      extendBody: true,
      body: navigationShell,
      bottomNavigationBar: SafeArea(
        child: Container(
          height: 96,
          padding: const EdgeInsets.all(12),
          margin: const EdgeInsets.symmetric(horizontal: 24),
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFF1A1A1A),
              borderRadius: BorderRadius.circular(50),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.2),
                  blurRadius: 10,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (var index = 0; index < _items.length; index++)
                    _BottomNavItem(
                      icon: _items[index],
                      label: [
                        context.l10n.navHome,
                        context.l10n.navSpaces,
                        context.l10n.navProfile,
                      ][index],
                      isSelected: navigationShell.currentIndex == index,
                      onTap: () => _select(context, ref, index),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _select(BuildContext context, WidgetRef ref, int index) {
    final signedIn = ref.read(authServiceProvider).currentUser != null;

    if (index == _profileBranch && !signedIn) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.l10n.signInRequired)));
      context.pushLogin();
      return;
    }

    navigationShell.goBranch(index, initialLocation: index == navigationShell.currentIndex);
  }
}

class _BottomNavItem extends StatelessWidget {
  const _BottomNavItem({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutQuart,
        width: 64,
        height: 64,
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.transparent,
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          semanticLabel: label,
          color: isSelected ? const Color(0xFF1A1A1A) : Colors.grey,
          size: 32,
        ),
      ),
    );
  }
}
