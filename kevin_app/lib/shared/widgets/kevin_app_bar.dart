import 'package:flutter/material.dart';
import '../utils/constants.dart';

/// Custom AppBar used across the Kevin app.
/// Provides consistent branding with the Kevin logo/icon.
class KevinAppBar extends StatelessWidget implements PreferredSizeWidget {
  const KevinAppBar({
    super.key,
    required this.title,
    this.actions,
    this.showKevinIcon = true,
    this.centerTitle = true,
    this.leading,
    this.elevation,
    this.backgroundColor,
  });

  final String title;
  final List<Widget>? actions;
  final bool showKevinIcon;
  final bool centerTitle;
  final Widget? leading;
  final double? elevation;
  final Color? backgroundColor;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppBar(
      leading: leading,
      centerTitle: centerTitle,
      elevation: elevation ?? 0,
      backgroundColor: backgroundColor ?? theme.colorScheme.surface,
      surfaceTintColor: Colors.transparent,
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showKevinIcon) ...[
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppConstants.primaryBlue, AppConstants.accentTeal],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Center(
                child: Text(
                  'K',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
          ],
          Text(
            title,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
      actions: actions,
    );
  }
}
