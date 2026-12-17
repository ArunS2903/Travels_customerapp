import 'package:flutter/material.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/app_logo.dart';
import '../../../../shared/widgets/notification_action.dart';
import '../../../authentication/models/customer.dart';

class HomeHeader extends StatelessWidget {
  const HomeHeader({
    super.key,
    required this.customer,
    required this.businessName,
    required this.unreadCount,
    required this.onTapNotifications,
    required this.onTapProfile,
    this.onExit,
  });

  final Customer? customer;
  final String? businessName;
  final int unreadCount;
  final VoidCallback onTapNotifications;
  final VoidCallback onTapProfile;
  final VoidCallback? onExit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final name = customer?.fullName.trim();

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageGutter,
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(color: colors.outlineVariant),
            ),
            child: const AppLogo(size: 30),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              businessName ?? AppConfig.appName,
              style: theme.textTheme.titleMedium,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (onExit != null)
            IconButton(
              tooltip: 'Exit app',
              onPressed: onExit,
              icon: const Icon(Icons.exit_to_app_rounded),
            ),
          NotificationAction(
            unreadCount: unreadCount,
            onPressed: onTapNotifications,
          ),
          IconButton(
            tooltip: 'Profile',
            onPressed: onTapProfile,
            icon: CircleAvatar(
              radius: 18,
              backgroundColor: colors.secondaryContainer,
              foregroundColor: colors.onSecondaryContainer,
              child: name == null || name.isEmpty
                  ? const Icon(Icons.person_outline_rounded, size: 20)
                  : Text(
                      Formatters.initials(name),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.onSecondaryContainer,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
