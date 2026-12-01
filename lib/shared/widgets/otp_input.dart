import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';

/// The segmented one-time-code field: a row of boxes, one digit each.
///
/// There is only one real [TextField] here and it is invisible. The boxes are
/// painted from its value, and tapping anywhere focuses it. That keeps the
/// platform behaviour that matters - SMS autofill via [AutofillHints.oneTimeCode],
/// the number keypad, paste, backspace across the whole code - which a row of
/// separate per-digit fields quietly loses.
///
/// Used by the OTP screen and by the manual code panel on the login screen, so
/// a code is entered the same way wherever it is asked for.
class OtpInput extends StatefulWidget {
  const OtpInput({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.length,
    required this.onChanged,
    this.hasError = false,
    this.enabled = true,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final int length;
  final ValueChanged<String> onChanged;
  final bool hasError;
  final bool enabled;

  @override
  State<OtpInput> createState() => _OtpInputState();
}

class _OtpInputState extends State<OtpInput> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onTextChanged);
    // The "next" box is highlighted only while focused, so the boxes have to
    // repaint when focus moves as well as when the text changes.
    widget.focusNode.addListener(_onTextChanged);
  }

  @override
  void didUpdateWidget(covariant OtpInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onTextChanged);
      widget.controller.addListener(_onTextChanged);
    }
    if (oldWidget.focusNode != widget.focusNode) {
      oldWidget.focusNode.removeListener(_onTextChanged);
      widget.focusNode.addListener(_onTextChanged);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTextChanged);
    widget.focusNode.removeListener(_onTextChanged);
    super.dispose();
  }

  void _onTextChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final value = widget.controller.text;

    return Stack(
      children: [
        // The real input, invisible but focusable and fully functional.
        Opacity(
          opacity: 0,
          child: TextField(
            controller: widget.controller,
            focusNode: widget.focusNode,
            enabled: widget.enabled,
            keyboardType: TextInputType.number,
            autofillHints: const [AutofillHints.oneTimeCode],
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(widget.length),
            ],
            onChanged: widget.onChanged,
          ),
        ),
        GestureDetector(
          onTap: widget.enabled ? widget.focusNode.requestFocus : null,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(widget.length, (index) {
              final hasDigit = index < value.length;
              final isNext = index == value.length && widget.focusNode.hasFocus;

              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: index == widget.length - 1 ? 0 : AppSpacing.sm,
                  ),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    height: 60,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(
                        color: widget.hasError
                            ? theme.colorScheme.error
                            : isNext
                                ? AppColors.brand
                                : theme.colorScheme.outline,
                        width: isNext || widget.hasError ? 1.8 : 1,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      hasDigit ? value[index] : '',
                      style: theme.textTheme.headlineSmall,
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ],
    );
  }
}
