import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/app_page_header.dart';
import '../../../shared/widgets/feedback.dart';
import '../../../shared/widgets/otp_input.dart';
import '../../../shared/widgets/primary_button.dart';
import '../models/auth_session.dart';
import '../providers/auth_controller.dart';
import 'reset_password_screen.dart';

/// Arguments for [OtpScreen].
///
/// Carries the challenge from the screen that requested the code, so this
/// screen knows the masked destination and the resend cooldown without
/// re-requesting - and so it never sends a second SMS just by being opened.
class OtpScreenArgs {
  const OtpScreenArgs({
    required this.identifier,
    required this.purpose,
    required this.challenge,
    this.registrationDraft,
  });

  /// The raw identifier the customer typed. Normalised inside the repository.
  final String identifier;

  final OtpPurpose purpose;
  final OtpChallenge challenge;

  /// For a registration, the details to submit once the code is verified. The
  /// account is only created after verification, so an unverified number can
  /// never end up attached to one.
  final RegistrationDraft? registrationDraft;
}

/// The signup details held between "send code" and "create account".
class RegistrationDraft {
  const RegistrationDraft({
    required this.fullName,
    required this.phone,
    required this.password,
    this.email,
  });

  final String fullName;
  final String phone;
  final String password;
  final String? email;
}

/// Enters and verifies a one-time code.
///
/// What happens on success depends on [OtpScreenArgs.purpose]:
///   - `login`          -> signs in directly
///   - `register`       -> creates the account with the held draft
///   - `resetPassword`  -> moves on to choose a new password
///   - `verifyPhone/Email` -> returns the verification token to the caller
class OtpScreen extends ConsumerStatefulWidget {
  const OtpScreen({super.key, required this.args});

  final OtpScreenArgs args;

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();

  Timer? _ticker;
  int _resendIn = 0;
  int _expiresIn = 0;

  /// The live challenge.
  ///
  /// Held in state rather than read from `widget.args`, because a resend
  /// replaces it: the server retires every older code for the destination the
  /// moment it mints a new one, so after a resend the original challenge
  /// describes a code that no longer verifies. Rendering from `widget.args`
  /// would keep showing that dead code in the development banner.
  late OtpChallenge _challenge;

  bool _isVerifying = false;
  bool _isResending = false;
  String? _error;

  int get _codeLength => ref
      .read(serverCapabilitiesProvider)
      .maybeWhen(
        data: (capabilities) => capabilities.otpLength,
        orElse: () => 6,
      );

  @override
  void initState() {
    super.initState();
    _challenge = widget.args.challenge;
    _startTimers(
      resendIn: _challenge.resendInSeconds,
      expiresIn: _challenge.expiresInSeconds,
    );

    // A mocked server discloses the code, so fill it in rather than making the
    // developer copy six digits off the banner above the field. The field stays
    // editable and `Clear` empties it, so entering a code by hand still works.
    if (_challenge.isDevelopmentCode) _controller.text = _challenge.devOtp!;

    // The development banner's action label reflects whether the field still
    // holds the disclosed code, and the field can be edited from the keyboard
    // without this screen rebuilding otherwise.
    _controller.addListener(_onCodeChanged);

    // Autofocus after the route transition settles, so the keyboard animates
    // in rather than fighting the page transition. Skipped when the code is
    // already filled in: raising the keyboard over the Verify button there
    // just buries the thing they came to tap.
    if (!_challenge.isDevelopmentCode) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _focusNode.requestFocus();
      });
    }
  }

  void _onCodeChanged() {
    if (mounted) setState(() {});
  }

  void _startTimers({required int resendIn, required int expiresIn}) {
    _ticker?.cancel();
    setState(() {
      _resendIn = resendIn;
      _expiresIn = expiresIn;
    });

    if (resendIn <= 0 && expiresIn <= 0) return;

    _ticker = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      setState(() {
        if (_resendIn > 0) _resendIn--;
        if (_expiresIn > 0) _expiresIn--;
      });

      if (_resendIn <= 0 && _expiresIn <= 0) timer.cancel();
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _controller.removeListener(_onCodeChanged);
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final code = _controller.text.trim();

    if (code.length != _codeLength) {
      setState(() => _error = 'Enter all $_codeLength digits.');
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _isVerifying = true;
      _error = null;
    });

    try {
      switch (widget.args.purpose) {
        case OtpPurpose.login:
          await _completeLogin(code);
        case OtpPurpose.register:
          await _completeRegistration(code);
        case OtpPurpose.resetPassword:
          await _continueToPasswordReset(code);
        case OtpPurpose.verifyPhone:
        case OtpPurpose.verifyEmail:
          await _returnVerificationToken(code);
      }
    } on ApiException catch (error) {
      if (!mounted) return;

      // An exhausted or expired code needs a new one, so say so plainly and
      // open the resend immediately rather than leaving them re-tapping Verify.
      if (error.code == ApiException.otpExpired ||
          error.code == ApiException.otpAttemptsExceeded) {
        setState(() {
          _error = error.message;
          _resendIn = 0;
          _expiresIn = 0;
        });
        _controller.clear();
      } else {
        setState(() => _error = error.message);
      }
    } finally {
      if (mounted) setState(() => _isVerifying = false);
    }
  }

  Future<void> _completeLogin(String code) async {
    await ref
        .read(authControllerProvider.notifier)
        .loginWithOtp(identifier: widget.args.identifier, code: code);
    // The router redirect handles navigation on success.
  }

  Future<void> _completeRegistration(String code) async {
    final draft = widget.args.registrationDraft;
    if (draft == null) {
      setState(() => _error = 'Something went wrong. Please start again.');
      return;
    }

    final verification = await ref
        .read(authRepositoryProvider)
        .verifyOtp(
          identifier: widget.args.identifier,
          purpose: OtpPurpose.register,
          code: code,
        );

    await ref
        .read(authControllerProvider.notifier)
        .registerWithPhone(
          fullName: draft.fullName,
          phone: draft.phone,
          email: draft.email,
          password: draft.password,
          verificationToken: verification.verificationToken,
        );

    if (mounted) {
      AppFeedback.showSuccess(
        context,
        'Welcome aboard. Your account is ready.',
      );
    }
  }

  Future<void> _continueToPasswordReset(String code) async {
    final verification = await ref
        .read(authRepositoryProvider)
        .verifyOtp(
          identifier: widget.args.identifier,
          purpose: OtpPurpose.resetPassword,
          code: code,
        );

    if (!mounted) return;

    context.pushReplacement(
      AppRoutes.resetPassword,
      extra: ResetPasswordArgs(
        identifier: widget.args.identifier,
        verificationToken: verification.verificationToken,
      ),
    );
  }

  Future<void> _returnVerificationToken(String code) async {
    final verification = await ref
        .read(authRepositoryProvider)
        .verifyOtp(
          identifier: widget.args.identifier,
          purpose: widget.args.purpose,
          code: code,
        );

    if (!mounted) return;
    // The caller (profile edit) awaits this token to complete its own update.
    if (context.canPop()) {
      context.pop(verification.verificationToken);
    } else {
      context.go(AppRoutes.editProfile);
    }
  }

  Future<void> _resend() async {
    setState(() {
      _isResending = true;
      _error = null;
    });

    try {
      final challenge = await ref
          .read(authRepositoryProvider)
          .sendOtp(
            identifier: widget.args.identifier,
            purpose: widget.args.purpose,
            // A registration resend has to carry the address again: there is
            // still no account, so the server has nowhere else to look.
            deliveryEmail: widget.args.registrationDraft?.email,
          );

      // Guarded before any setState: the request is awaited, so this screen
      // may have been popped while it was in flight.
      if (!mounted) return;

      // Adopt the new challenge: the code it carries is now the only one the
      // server will accept, and the banner reads from this.
      setState(() => _challenge = challenge);

      _controller.clear();
      _startTimers(
        resendIn: challenge.resendInSeconds,
        expiresIn: challenge.expiresInSeconds,
      );

      if (challenge.isDevelopmentCode) {
        // Re-fill, for the same reason as on first open.
        _controller.text = challenge.devOtp!;
      } else {
        _focusNode.requestFocus();
      }

      AppFeedback.showSuccess(
        context,
        challenge.isDevelopmentCode
            ? 'New development code: ${challenge.devOtp}'
            : 'A new code is on its way.',
      );
    } on ApiException catch (error) {
      if (!mounted) return;

      // The server's cooldown is authoritative; adopt whatever it tells us.
      final retryAfter = error.details?['retryAfterSeconds'];
      if (retryAfter is num) {
        setState(() => _resendIn = retryAfter.toInt());
        _startTimers(resendIn: retryAfter.toInt(), expiresIn: _expiresIn);
      }
      AppFeedback.showError(context, error);
    } finally {
      if (mounted) setState(() => _isResending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final args = widget.args;
    final isBusy = _isVerifying || ref.watch(authControllerProvider).isBusy;

    return Scaffold(
      appBar: AppPageHeader(title: Text(args.purpose.screenTitle)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.pageGutter),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  // The icon follows where the code actually went, not what
                  // the customer typed. A message bubble beside "check your
                  // email" is a small lie that costs a support call.
                  _challenge.wasEmailed ||
                          args.purpose == OtpPurpose.verifyEmail
                      ? Icons.mark_email_unread_outlined
                      : Icons.sms_outlined,
                  size: 28,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Text(
                'Enter the $_codeLength-digit code',
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text.rich(
                TextSpan(
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  children: [
                    TextSpan(
                      // Name the actual transport so customers know where to
                      // look for the code.
                      text: _challenge.wasEmailed
                          ? 'We emailed it to '
                          : _challenge.deliveryChannel == 'whatsapp'
                          ? 'We sent it by WhatsApp to '
                          : 'We sent it by SMS to ',
                    ),
                    TextSpan(
                      text:
                          _challenge.deliveredTo ??
                          _challenge.maskedDestination,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const TextSpan(text: '.'),
                  ],
                ),
              ),

              if (_challenge.wasEmailed) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  // Said plainly because the customer typed a phone number and
                  // is, by default, watching their messages.
                  'This is the email address registered against '
                  '${_challenge.maskedDestination}. Check your spam folder '
                  'if it has not arrived.',
                  style: theme.textTheme.bodySmall,
                ),
              ],

              const SizedBox(height: AppSpacing.xxl),

              // Development affordance: the backend only returns `devOtp` when
              // its SMS provider is mocked and it is not in production. Without
              // this, the OTP flow would be untestable without an SMS gateway.
              if (_challenge.isDevelopmentCode) ...[
                AppBanner(
                  icon: Icons.construction_rounded,
                  accent: AppColors.warning,
                  message:
                      'Developer Mode: delivery is mocked on the server, so the code is '
                      'shown here instead of being sent. Temporary code: ${_challenge.devOtp}',
                  // The code is filled in already, so the action is the way
                  // back out of that: empty the field and type one by hand.
                  actionLabel: _controller.text == _challenge.devOtp
                      ? 'Clear and type it myself'
                      : 'Fill it in',
                  onAction: () {
                    if (_controller.text == _challenge.devOtp) {
                      _controller.clear();
                      _focusNode.requestFocus();
                    } else {
                      _controller.text = _challenge.devOtp!;
                    }
                    setState(() => _error = null);
                  },
                ),
                const SizedBox(height: AppSpacing.xl),
              ],

              OtpInput(
                controller: _controller,
                focusNode: _focusNode,
                length: _codeLength,
                hasError: _error != null,
                enabled: !isBusy,
                onChanged: (value) {
                  if (_error != null) setState(() => _error = null);
                  // Verify as soon as the last digit lands - nobody wants to
                  // reach for a button after typing a code.
                  if (value.length == _codeLength) _submit();
                },
              ),

              if (_error != null) ...[
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Icon(
                      Icons.error_outline_rounded,
                      size: 16,
                      color: theme.colorScheme.error,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        _error!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                    ),
                  ],
                ),
              ],

              const SizedBox(height: AppSpacing.xl),

              if (_expiresIn > 0)
                Text(
                  'This code expires in ${Formatters.countdown(_expiresIn)}.',
                  style: theme.textTheme.bodySmall,
                )
              else
                Text(
                  'This code has expired. Request a new one.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),

              const SizedBox(height: AppSpacing.xxl),

              // Always enabled: `_submit` validates the length and explains
              // what is missing, which beats a dead button with no reason.
              PrimaryButton(
                label: 'Verify',
                isLoading: isBusy,
                onPressed: _submit,
              ),

              const SizedBox(height: AppSpacing.md),

              Center(
                child: _resendIn > 0
                    ? Text(
                        'Resend available in ${Formatters.countdown(_resendIn)}',
                        style: theme.textTheme.bodySmall,
                      )
                    : TextButton.icon(
                        onPressed: _isResending ? null : _resend,
                        icon: _isResending
                            ? const SizedBox(
                                height: 15,
                                width: 15,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.refresh_rounded, size: 18),
                        label: Text(_isResending ? 'Sending' : 'Resend code'),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
