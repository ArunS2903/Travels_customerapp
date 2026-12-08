import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/routing/app_routes.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';

/// Shared Help & Quick Guide modal bottom sheet used from the bottom bar.
void showHelpGuideSheet(
  BuildContext context, {
  VoidCallback? onOpenSafety,
}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) {
      final theme = Theme.of(sheetContext);
      final appColors = sheetContext.appColors;

      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.pageGutter,
            0,
            AppSpacing.pageGutter,
            AppSpacing.xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.help_outline_rounded,
                    size: 22,
                    color: appColors.homeBlue,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Help & Quick Guide',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: appColors.homeNavy,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'How to book a trip in 3 simple steps:',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: AppSpacing.md),
              const _HelpStep(
                icon: Icons.calendar_month_rounded,
                title: '1. Select pickup & dates',
                subtitle:
                    'Choose your pickup location, start date, return date, and pickup time.',
              ),
              const SizedBox(height: AppSpacing.md),
              const _HelpStep(
                icon: Icons.directions_car_filled_rounded,
                title: '2. View all vehicles & availability',
                subtitle:
                    'See every vehicle with live Available or Already Booked status.',
              ),
              const SizedBox(height: AppSpacing.md),
              const _HelpStep(
                icon: Icons.verified_rounded,
                title: '3. Confirm & track live',
                subtitle:
                    'Confirm with Online Payment or Cash on Pay and track your trip.',
              ),
              const SizedBox(height: AppSpacing.lg),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.headset_mic_rounded, color: appColors.homeBlue),
                title: const Text('FAQs & Contact Support'),
                subtitle: const Text('Call, WhatsApp, email, or read FAQs'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  context.push(AppRoutes.support);
                },
              ),
              if (onOpenSafety != null)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    Icons.verified_user_rounded,
                    color: appColors.homeSafetyAccent,
                  ),
                  title: const Text('Safety & Travel Guidelines'),
                  subtitle: const Text('Verified drivers and trip tracking'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    onOpenSafety();
                  },
                ),
            ],
          ),
        ),
      );
    },
  );
}

class _HelpStep extends StatelessWidget {
  const _HelpStep({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appColors = context.appColors;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 36,
          width: 36,
          decoration: BoxDecoration(
            color: appColors.homeSoftBlue,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 19, color: appColors.homeBlue),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(subtitle, style: theme.textTheme.bodySmall),
            ],
          ),
        ),
      ],
    );
  }
}
