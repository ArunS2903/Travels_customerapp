import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/app_page_header.dart';
import '../../../shared/widgets/feedback.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/section_card.dart';
import '../../authentication/providers/auth_controller.dart';
import 'widgets/business_contact_card.dart';

/// Customer support.
///
/// Reachable without signing in - someone who cannot get into their account is
/// exactly who needs support most - so everything here comes from the
/// unauthenticated `GET /public/business-contact`.
class SupportScreen extends ConsumerWidget {
  const SupportScreen({super.key});

  Future<void> _openUrl(BuildContext context, String url) async {
    try {
      final launched = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
      if (!launched && context.mounted) {
        AppFeedback.showError(context, 'Could not open that link.');
      }
    } on Object {
      if (context.mounted) {
        AppFeedback.showError(context, 'That link is not valid.');
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final contactState = ref.watch(businessContactProvider);
    final isSignedIn = ref.watch(authControllerProvider).isAuthenticated;

    return Scaffold(
      appBar: AppPageHeader(title: const Text('Support')),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(businessContactProvider),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.pageGutter,
            AppSpacing.md,
            AppSpacing.pageGutter,
            AppSpacing.xxl,
          ),
          children: [
            const BusinessContactCard(
              title: 'Contact the operator',
              subtitle:
                  'For questions about a booking, a fare, or lost property.',
            ),
            const SizedBox(height: AppSpacing.lg),

            if (isSignedIn) ...[
              SectionCard(
                title: 'Before you call',
                icon: Icons.lightbulb_outline_rounded,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Have your booking reference to hand - it is on the booking details '
                      'screen. It is the quickest way for the operator to '
                      'find your trip.',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    SecondaryButton(
                      label: 'Open my bookings',
                      icon: Icons.receipt_long_outlined,
                      onPressed: () => context.push(AppRoutes.bookings),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
            ],

            contactState.maybeWhen(
              data: (contact) {
                if (!contact.hasTerms &&
                    !contact.hasPrivacy &&
                    (contact.websiteUrl ?? '').isEmpty) {
                  return const SizedBox.shrink();
                }

                return SectionCard(
                  title: 'Legal',
                  icon: Icons.gavel_rounded,
                  child: Column(
                    children: [
                      if (contact.hasTerms)
                        ListTile(
                          onTap: () => _openUrl(context, contact.termsUrl!),
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(
                            Icons.description_outlined,
                            size: 20,
                          ),
                          title: const Text('Terms of service'),
                          trailing: const Icon(
                            Icons.open_in_new_rounded,
                            size: 17,
                          ),
                        ),
                      if (contact.hasPrivacy)
                        ListTile(
                          onTap: () => _openUrl(context, contact.privacyUrl!),
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(
                            Icons.privacy_tip_outlined,
                            size: 20,
                          ),
                          title: const Text('Privacy policy'),
                          trailing: const Icon(
                            Icons.open_in_new_rounded,
                            size: 17,
                          ),
                        ),
                      if ((contact.websiteUrl ?? '').isNotEmpty)
                        ListTile(
                          onTap: () => _openUrl(context, contact.websiteUrl!),
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.language_rounded, size: 20),
                          title: const Text('Website'),
                          trailing: const Icon(
                            Icons.open_in_new_rounded,
                            size: 17,
                          ),
                        ),
                    ],
                  ),
                );
              },
              orElse: () => const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}
