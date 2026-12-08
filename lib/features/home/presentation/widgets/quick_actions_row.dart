import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';

/// Quick Actions row: Save Home & Office, My Bookings, Support, Offers & Discounts.
class QuickActionsRow extends StatelessWidget {
  const QuickActionsRow({
    super.key,
    required this.onSavedPlaces,
    required this.onBookings,
    required this.onSupport,
    required this.onOffers,
    required this.onViewAll,
  });

  final VoidCallback onSavedPlaces;
  final VoidCallback onBookings;
  final VoidCallback onSupport;
  final VoidCallback onOffers;
  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appColors = context.appColors;

    final actions = <({
      IconData icon,
      Color accent,
      String label,
      VoidCallback onTap,
    })>[
      (
        icon: Icons.home_rounded,
        accent: appColors.homeBlue,
        label: 'Save Home\n& Office',
        onTap: onSavedPlaces,
      ),
      (
        icon: Icons.event_note_rounded,
        accent: appColors.homeBlue,
        label: 'My Bookings',
        onTap: onBookings,
      ),
      (
        icon: Icons.headset_mic_rounded,
        accent: appColors.homeBlue,
        label: 'Support',
        onTap: onSupport,
      ),
      (
        icon: Icons.card_giftcard_rounded,
        accent: AppColors.accentAmber,
        label: 'Offers &\nDiscounts',
        onTap: onOffers,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Quick Actions',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: appColors.homeNavy,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            InkWell(
              onTap: onViewAll,
              borderRadius: BorderRadius.circular(AppRadius.sm),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'More',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: appColors.homeBlue,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.arrow_forward_rounded,
                      size: 15,
                      color: appColors.homeBlue,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm + 2),
        Row(
          children: List.generate(actions.length, (index) {
            final item = actions[index];
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  right: index == actions.length - 1 ? 0 : 8,
                ),
                child: _ActionCard(
                  icon: item.icon,
                  accent: item.accent,
                  label: item.label,
                  onTap: item.onTap,
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.icon,
    required this.accent,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final Color accent;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appColors = context.appColors;

    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: Container(
          height: 94,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: theme.colorScheme.outline),
            boxShadow: [
              BoxShadow(
                color: appColors.cardElevationShadow,
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 28, color: accent),
              const SizedBox(height: 7),
              Text(
                label,
                textAlign: TextAlign.center,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: appColors.homeNavy,
                  fontWeight: FontWeight.w700,
                  fontSize: 11,
                  height: 1.18,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
