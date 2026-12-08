import 'package:flutter/material.dart';

import '../../core/theme/app_spacing.dart';

/// Shared header for secondary screens, including screens opened by a link.
class AppPageHeader extends StatelessWidget implements PreferredSizeWidget {
  const AppPageHeader({super.key, required this.title, this.actions});

  static const double height = 64;

  final Widget title;
  final List<Widget>? actions;

  @override
  Size get preferredSize => const Size.fromHeight(height);

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return AppBar(
      toolbarHeight: height,
      leadingWidth: AppSpacing.pageGutter + AppSpacing.minTapTarget,
      leading: Padding(
        padding: const EdgeInsetsDirectional.only(start: AppSpacing.md),
        child: Center(
          child: IconButton.filledTonal(
            style: IconButton.styleFrom(
              minimumSize: const Size.square(AppSpacing.minTapTarget),
              foregroundColor: colors.onSecondaryContainer,
              backgroundColor: colors.secondaryContainer,
            ),
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const BackButtonIcon(),
          ),
        ),
      ),
      titleSpacing: AppSpacing.sm,
      title: DefaultTextStyle.merge(
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        child: title,
      ),
      actions: actions,
      actionsPadding: const EdgeInsetsDirectional.only(end: AppSpacing.sm),
    );
  }
}
