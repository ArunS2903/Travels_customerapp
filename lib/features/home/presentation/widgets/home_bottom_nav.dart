import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';

/// Fixed bottom navigation bar matching the Home / Bookings / Support / More
/// layout with a highlighted active pill.
class HomeBottomNav extends StatelessWidget {
  const HomeBottomNav({
    super.key,
    required this.onTapHome,
    required this.onTapBookings,
    required this.onTapSupport,
    required this.onTapMore,
  });

  final VoidCallback onTapHome;
  final VoidCallback onTapBookings;
  final VoidCallback onTapSupport;
  final VoidCallback onTapMore;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appColors = context.appColors;
    final bottomPadding = MediaQuery.paddingOf(context).bottom;

    return Container(
      padding: EdgeInsets.fromLTRB(
        10,
        8,
        10,
        8 + bottomPadding,
      ),
      decoration: BoxDecoration(
        color: appColors.navBarBackground,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.xl),
        ),
        border: Border(
          top: BorderSide(color: theme.colorScheme.outline),
        ),
        boxShadow: [
          BoxShadow(
            color: appColors.cardElevationShadow,
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: _NavItem(
              icon: Icons.home_rounded,
              label: 'Home',
              isActive: true,
              onTap: onTapHome,
            ),
          ),
          Expanded(
            child: _NavItem(
              icon: Icons.event_note_rounded,
              label: 'Bookings',
              isActive: false,
              onTap: onTapBookings,
            ),
          ),
          Expanded(
            child: _NavItem(
              icon: Icons.headset_mic_rounded,
              label: 'Support',
              isActive: false,
              onTap: onTapSupport,
            ),
          ),
          Expanded(
            child: _NavItem(
              icon: Icons.more_horiz_rounded,
              label: 'More',
              isActive: false,
              onTap: onTapMore,
            ),
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appColors = context.appColors;

    final activeColor = appColors.accentPink;
    final inactiveColor = theme.colorScheme.onSurfaceVariant;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
          decoration: isActive
              ? BoxDecoration(
                  color: appColors.navActivePill,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  border: Border.all(color: appColors.navActiveBorder),
                )
              : null,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 22,
                color: isActive ? activeColor : inactiveColor,
              ),
              const SizedBox(height: 3),
              Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: isActive ? activeColor : inactiveColor,
                  fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                  fontSize: 11.5,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
