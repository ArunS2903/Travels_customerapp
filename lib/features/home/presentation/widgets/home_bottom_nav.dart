import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';

enum BottomNavTab { home, bookings, support, help }

/// Fixed bottom navigation bar with Home / Bookings / Support / Help.
class HomeBottomNav extends StatelessWidget {
  const HomeBottomNav({
    super.key,
    required this.onTapHome,
    required this.onTapBookings,
    required this.onTapSupport,
    required this.onTapHelp,
    this.activeTab = BottomNavTab.home,
  });

  final VoidCallback onTapHome;
  final VoidCallback onTapBookings;
  final VoidCallback onTapSupport;
  final VoidCallback onTapHelp;
  final BottomNavTab activeTab;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appColors = context.appColors;
    final bottomPadding = MediaQuery.paddingOf(context).bottom;

    return Container(
      padding: EdgeInsets.fromLTRB(
        10,
        6,
        10,
        4 + bottomPadding,
      ),
      decoration: BoxDecoration(
        color: appColors.navBarBackground,
        border: Border(
          top: BorderSide(color: theme.colorScheme.outline),
        ),
        boxShadow: [
          BoxShadow(
            color: appColors.cardElevationShadow,
            blurRadius: 14,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: _NavItem(
              icon: Icons.home_rounded,
              label: 'Home',
              isActive: activeTab == BottomNavTab.home,
              onTap: onTapHome,
            ),
          ),
          Expanded(
            child: _NavItem(
              icon: Icons.event_note_rounded,
              label: 'Bookings',
              isActive: activeTab == BottomNavTab.bookings,
              onTap: onTapBookings,
            ),
          ),
          Expanded(
            child: _NavItem(
              icon: Icons.headset_mic_rounded,
              label: 'Support',
              isActive: activeTab == BottomNavTab.support,
              onTap: onTapSupport,
            ),
          ),
          Expanded(
            child: _NavItem(
              icon: Icons.help_outline_rounded,
              label: 'Help',
              isActive: activeTab == BottomNavTab.help,
              onTap: onTapHelp,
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

    final activeColor = appColors.homeBlue;
    final inactiveColor = theme.colorScheme.onSurfaceVariant;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Padding(
          padding: const EdgeInsets.only(top: 6, bottom: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 24,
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
              const SizedBox(height: 4),
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                height: 2.5,
                width: isActive ? 42 : 0,
                decoration: BoxDecoration(
                  color: isActive ? activeColor : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
