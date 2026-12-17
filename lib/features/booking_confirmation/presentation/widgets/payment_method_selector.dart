import 'package:flutter/material.dart';

import '../../../../core/constants/booking_status.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';

/// Payment method chooser.
///
/// The list comes from the quote response, which is the operator's own answer
/// about what they can take right now - so Online Payment never appears when
/// neither a UPI ID nor a gateway is configured on the server, and the
/// customer is never offered something that would be refused on submission.
///
/// Nothing here captures card details or takes a payment. Online Payment is a
/// UPI deep link into the operator's own account; the customer submits the
/// receipt reference afterwards and an administrator confirms it - which is
/// why the option says the booking is marked paid "once the payment is
/// confirmed" rather than implying the app knows when money moved.
class PaymentMethodSelector extends StatelessWidget {
  const PaymentMethodSelector({
    super.key,
    required this.selected,
    required this.onSelected,
    required this.offered,
    required this.labelFor,
  });

  final PaymentMethod? selected;
  final ValueChanged<PaymentMethod> onSelected;
  final List<PaymentMethod> offered;
  final String Function(PaymentMethod) labelFor;

  @override
  Widget build(BuildContext context) {
    if (offered.isEmpty) {
      return const Text('No payment methods are available for this quote.');
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final method in offered) ...[
          _MethodTile(
            method: method,
            label: labelFor(method),
            isSelected: method == selected,
            onTap: () => onSelected(method),
          ),
          if (method != offered.last) const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}

/// A selectable option row.
///
/// Used instead of [RadioListTile], whose `groupValue`/`onChanged` are
/// deprecated in current Flutter in favour of a `RadioGroup` ancestor; a plain
/// tile is simpler than threading that through for two options.
class _MethodTile extends StatelessWidget {
  const _MethodTile({
    required this.method,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final PaymentMethod method;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.brand.withValues(
                  alpha: theme.brightness == Brightness.dark ? 0.14 : 0.1,
                )
              : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: isSelected ? AppColors.brand : theme.colorScheme.outline,
            width: isSelected ? 1.6 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              method.icon,
              size: 20,
              color: isSelected
                  ? AppColors.brand
                  : theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: Text(label, style: theme.textTheme.titleSmall)),
            Icon(
              isSelected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_off_rounded,
              size: 20,
              color: isSelected ? AppColors.brand : theme.colorScheme.outline,
            ),
          ],
        ),
      ),
    );
  }
}
