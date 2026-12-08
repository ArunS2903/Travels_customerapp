import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/widgets/app_logo.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/feedback.dart';
import '../../../shared/widgets/otp_input.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/section_card.dart';
import '../models/auth_session.dart';
import '../providers/auth_controller.dart';
import 'otp_screen.dart';

/// Sign-in, covering the three options the brief calls for:
///
///   A. mobile number + password   -> the Password tab
///   B. mobile number + OTP        -> the "Email a code" tab
///   C. email + password           -> the Password tab
///
/// Option B is mobile-number-based authentication whose code arrives by
/// email: the customer proves the number by proving the inbox registered
/// against it. The server decides that - see OTP_PHONE_DELIVERY - so this
/// screen reads the challenge's `deliveryChannel` rather than assuming.
///
/// A and C share one field because the server accepts either; which one the
/// customer typed is decided by looking for an `@`. That is one less decision
/// to make on a screen people use half-asleep.
///
/// The "Email a code" tab also carries a *manual* option, which requests the
/// code and then stays here rather than pushing [OtpScreen]: the code and the
/// box you type it into sit on this one page. Where the server's delivery
/// provider is mocked - the default for a local backend, so nothing needs
/// configuring - the response carries the code itself and this screen displays
/// it, making the whole sign-in testable on one screen with no inbox and no
/// SMS gateway. On a real deployment the code is never disclosed and the panel
/// just asks for it.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController = TabController(
    length: 2,
    vsync: this,
  );

  final _passwordFormKey = GlobalKey<FormState>();
  final _otpFormKey = GlobalKey<FormState>();

  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();
  final _otpPhoneController = TextEditingController();
  final _manualCodeController = TextEditingController();

  bool _isSubmitting = false;
  bool _isRequestingOtp = false;

  /// Field errors returned by the API, cleared as soon as the field is edited.
  String? _identifierError;
  String? _passwordError;
  String? _otpPhoneError;

  // --- Manual OTP, requested and verified without leaving this page ---------

  /// The outstanding challenge for the manual option. Non-null means the panel
  /// under the OTP form is open and a code is live.
  OtpChallenge? _manualChallenge;

  /// The identifier that challenge was minted against, held separately from the
  /// text field: editing the number after requesting a code must not verify
  /// against an identifier the code never belonged to.
  String _manualIdentifier = '';

  bool _isRequestingManualOtp = false;
  bool _isVerifyingManualOtp = false;
  String? _manualCodeError;

  /// Focus for the segmented code boxes, which need it to light the next box.
  final _manualFocusNode = FocusNode();

  /// One ticker drives both countdowns, as on the OTP screen.
  Timer? _manualTicker;
  int _manualResendIn = 0;
  int _manualExpiresIn = 0;

  /// Digits the server expects, so the panel can reject a short code without a
  /// round trip. Falls back to 6, which is the server's own default.
  int get _codeLength => ref
      .read(serverCapabilitiesProvider)
      .maybeWhen(
        data: (capabilities) => capabilities.otpLength,
        orElse: () => 6,
      );

  @override
  void initState() {
    super.initState();

    // An expired session redirects here with a message to explain why.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final message = ref.read(authControllerProvider).message;
      if (message != null && mounted) {
        AppFeedback.showInfo(context, message);
        ref.read(authControllerProvider.notifier).consumeMessage();
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _identifierController.dispose();
    _passwordController.dispose();
    _otpPhoneController.dispose();
    _manualCodeController.dispose();
    _manualFocusNode.dispose();
    _manualTicker?.cancel();
    super.dispose();
  }

  void _applyFieldErrors(ApiException error) {
    final fields = error.fieldErrors;
    setState(() {
      _identifierError = fields['phone'] ?? fields['email'];
      _passwordError = fields['password'];
      _otpPhoneError = fields['phone'];
    });
  }

  Future<void> _signInWithPassword() async {
    setState(() {
      _identifierError = null;
      _passwordError = null;
    });

    if (!(_passwordFormKey.currentState?.validate() ?? false)) return;

    FocusScope.of(context).unfocus();
    setState(() => _isSubmitting = true);

    try {
      await ref
          .read(authControllerProvider.notifier)
          .loginWithPassword(
            identifier: _identifierController.text,
            password: _passwordController.text,
          );
      // The router's redirect takes over from here; no explicit navigation.
    } on ApiException catch (error) {
      if (!mounted) return;

      if (error.code == ApiException.validation) {
        _applyFieldErrors(error);
      } else if (error.code == ApiException.invalidCredentials) {
        // Deliberately shown against the password field rather than as a
        // snackbar, because that is where the customer is looking.
        setState(() => _passwordError = error.message);
      } else {
        AppFeedback.showError(context, error);
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  /// Requests a login code and hands off to the OTP screen, which does the
  /// verification and the sign-in.
  Future<void> _requestLoginCode() async {
    setState(() => _otpPhoneError = null);
    if (!(_otpFormKey.currentState?.validate() ?? false)) return;

    FocusScope.of(context).unfocus();
    setState(() => _isRequestingOtp = true);

    final identifier = _otpPhoneController.text.trim();

    try {
      final challenge = await ref
          .read(authRepositoryProvider)
          .sendOtp(identifier: identifier, purpose: OtpPurpose.login);

      if (!mounted) return;

      context.push(
        AppRoutes.otp,
        extra: OtpScreenArgs(
          identifier: identifier,
          purpose: OtpPurpose.login,
          challenge: challenge,
        ),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      _reportOtpRequestError(error);
    } finally {
      if (mounted) setState(() => _isRequestingOtp = false);
    }
  }

  /// The manual option: request a login code and stay put.
  ///
  /// Nothing is pushed, so the code, the input and the sign-in button all live
  /// on this page. When the server's provider is mocked it returns the code in
  /// the response and [_buildManualOtpPanel] shows it - which is the point of
  /// the option, and needs no setup to work.
  Future<void> _requestManualCode() async {
    setState(() {
      _otpPhoneError = null;
      _manualCodeError = null;
    });

    if (!(_otpFormKey.currentState?.validate() ?? false)) return;

    FocusScope.of(context).unfocus();
    setState(() => _isRequestingManualOtp = true);

    final identifier = _otpPhoneController.text.trim();

    try {
      final challenge = await ref
          .read(authRepositoryProvider)
          .sendOtp(identifier: identifier, purpose: OtpPurpose.login);

      if (!mounted) return;

      setState(() {
        _manualChallenge = challenge;
        _manualIdentifier = identifier;
        // Pre-filled where the server disclosed it, so testing is one tap.
        _manualCodeController.text = challenge.devOtp ?? '';
      });

      _startManualTimers(
        resendIn: challenge.resendInSeconds,
        expiresIn: challenge.expiresInSeconds,
      );

      // The boxes only light the next slot while focused, and a real delivery
      // leaves them empty and waiting.
      if (!challenge.isDevelopmentCode) _manualFocusNode.requestFocus();

      if (!challenge.isDevelopmentCode) {
        // A real delivery: the code is not ours to show, so say where it went.
        AppFeedback.showInfo(
          context,
          'Code sent to ${challenge.deliveredTo ?? challenge.maskedDestination}.',
        );
      }
    } on ApiException catch (error) {
      if (!mounted) return;

      // The server's cooldown is authoritative; adopt whatever it reports so
      // the resend countdown cannot drift optimistically ahead of it.
      final retryAfter = error.details?['retryAfterSeconds'];
      if (retryAfter is num && _manualChallenge != null) {
        _startManualTimers(
          resendIn: retryAfter.toInt(),
          expiresIn: _manualExpiresIn,
        );
      }

      _reportOtpRequestError(error);
    } finally {
      if (mounted) setState(() => _isRequestingManualOtp = false);
    }
  }

  /// Drives the expiry and resend countdowns in the manual panel. One periodic
  /// timer for both, cancelled as soon as neither has anything left to count.
  void _startManualTimers({required int resendIn, required int expiresIn}) {
    _manualTicker?.cancel();
    setState(() {
      _manualResendIn = resendIn;
      _manualExpiresIn = expiresIn;
    });

    if (resendIn <= 0 && expiresIn <= 0) return;

    _manualTicker = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      setState(() {
        if (_manualResendIn > 0) _manualResendIn--;
        if (_manualExpiresIn > 0) _manualExpiresIn--;
      });

      if (_manualResendIn <= 0 && _manualExpiresIn <= 0) timer.cancel();
    });
  }

  /// Shared by both request paths: these failures mean the same thing whether
  /// the code was headed for this page or the next one.
  void _reportOtpRequestError(ApiException error) {
    if (error.code == ApiException.accountNotFound) {
      setState(() => _otpPhoneError = error.message);
    } else if (error.code == ApiException.validation) {
      setState(
        () => _otpPhoneError = error.fieldErrors['phone'] ?? error.message,
      );
    } else {
      AppFeedback.showError(context, error);
    }
  }

  /// Verifies the code typed into the panel and signs in, without navigating.
  Future<void> _verifyManualCode() async {
    final code = _manualCodeController.text.trim();

    setState(() => _manualCodeError = null);

    if (code.length != _codeLength) {
      setState(() => _manualCodeError = 'Enter all $_codeLength digits.');
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _isVerifyingManualOtp = true);

    try {
      await ref
          .read(authControllerProvider.notifier)
          .loginWithOtp(identifier: _manualIdentifier, code: code);
      // Signed in; the router's redirect takes this screen down.
    } on ApiException catch (error) {
      if (!mounted) return;

      if (error.code == ApiException.accountNotFound ||
          error.code == ApiException.accountSuspended) {
        // Nothing about the code is the problem, so retire the panel and put
        // the message where the number is.
        setState(() {
          _manualChallenge = null;
          _otpPhoneError = error.message;
        });
      } else if (error.code == ApiException.validation) {
        setState(
          () => _manualCodeError = error.fieldErrors['otp'] ?? error.message,
        );
      } else {
        // Wrong, expired or exhausted: shown against the field it was typed in.
        setState(() => _manualCodeError = error.message);
      }
    } finally {
      if (mounted) setState(() => _isVerifyingManualOtp = false);
    }
  }

  void _closeManualPanel() {
    _manualTicker?.cancel();
    setState(() {
      _manualChallenge = null;
      _manualIdentifier = '';
      _manualCodeError = null;
      _manualResendIn = 0;
      _manualExpiresIn = 0;
      _manualCodeController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final businessName = ref
        .watch(businessContactProvider)
        .maybeWhen(data: (contact) => contact.businessName, orElse: () => null);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                // Keeps the submit button reachable above the keyboard.
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.pageGutter,
                  AppSpacing.xxl,
                  AppSpacing.pageGutter,
                  AppSpacing.lg + MediaQuery.viewInsetsOf(context).bottom * 0.1,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(AppRadius.xl),
                        border: Border.all(
                          color: theme.colorScheme.outlineVariant,
                        ),
                      ),
                      child: const AppLogo(size: 48),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    Text('Welcome back', style: theme.textTheme.displaySmall),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      businessName == null
                          ? 'Sign in to book your ride.'
                          : 'Sign in to book with $businessName.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxl),

                    SectionCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(AppRadius.md),
                            ),
                            child: TabBar(
                              controller: _tabController,
                              dividerColor: Colors.transparent,
                              indicatorSize: TabBarIndicatorSize.tab,
                              indicator: BoxDecoration(
                                color: theme.colorScheme.surface,
                                borderRadius: BorderRadius.circular(
                                  AppRadius.md,
                                ),
                                border: Border.all(
                                  color: theme.colorScheme.outline,
                                ),
                              ),
                              tabs: const [
                                Tab(text: 'Password'),
                                Tab(text: 'Email a code'),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xxl),
                          // AnimatedSize keeps the card from jumping as the two tabs
                          // have different heights.
                          AnimatedBuilder(
                            animation: _tabController,
                            builder: (context, _) => AnimatedSize(
                              duration: const Duration(milliseconds: 200),
                              curve: Curves.easeOut,
                              alignment: Alignment.topCenter,
                              child: _tabController.index == 0
                                  ? _buildPasswordForm()
                                  : _buildOtpForm(),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.pageGutter,
                0,
                AppSpacing.pageGutter,
                AppSpacing.md,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('New here?', style: theme.textTheme.bodySmall),
                  TextButton(
                    onPressed: () => context.push(AppRoutes.register),
                    child: const Text('Create an account'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPasswordForm() {
    return Form(
      key: _passwordFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppTextField(
            controller: _identifierController,
            label: 'Mobile number or email',
            hint: 'Phone number or email',
            prefixIcon: Icons.person_outline_rounded,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.username],
            serverError: _identifierError,
            onChanged: (_) {
              if (_identifierError != null) {
                setState(() => _identifierError = null);
              }
            },
            validator: (value) {
              final text = (value ?? '').trim();
              if (text.isEmpty) {
                return 'Enter your mobile number or email address.';
              }
              return Validators.looksLikeEmail(text)
                  ? Validators.email(text)
                  : Validators.phone(text);
            },
          ),
          const SizedBox(height: AppSpacing.lg),
          AppTextField(
            controller: _passwordController,
            label: 'Password',
            obscureText: true,
            prefixIcon: Icons.lock_outline_rounded,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.password],
            serverError: _passwordError,
            onChanged: (_) {
              if (_passwordError != null) setState(() => _passwordError = null);
            },
            validator: Validators.passwordPresent,
            onSubmitted: (_) => _signInWithPassword(),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => context.push(AppRoutes.forgotPassword),
              child: const Text('Forgot password?'),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          PrimaryButton(
            label: 'Sign in',
            isLoading: _isSubmitting,
            onPressed: _signInWithPassword,
          ),
        ],
      ),
    );
  }

  Widget _buildOtpForm() {
    final theme = Theme.of(context);
    final isBusy =
        _isRequestingOtp || _isRequestingManualOtp || _isVerifyingManualOtp;

    return Form(
      key: _otpFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppTextField(
            controller: _otpPhoneController,
            label: 'Mobile number',
            hint: 'Phone number',
            prefixIcon: Icons.smartphone_rounded,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.telephoneNumber],
            enabled: !isBusy,
            inputFormatters: [
              // Digits and a leading plus only, so the number cannot arrive at
              // the normaliser full of punctuation.
              FilteringTextInputFormatter.allow(RegExp(r'[0-9+\s]')),
              LengthLimitingTextInputFormatter(16),
            ],
            serverError: _otpPhoneError,
            onChanged: (_) {
              if (_otpPhoneError != null) setState(() => _otpPhoneError = null);
              // A live code belongs to the number it was minted for. Retiring
              // the panel is clearer than leaving a code on screen that would
              // be verified against a number nobody asked about.
              if (_manualChallenge != null &&
                  _otpPhoneController.text.trim() != _manualIdentifier) {
                _closeManualPanel();
              }
            },
            validator: Validators.phone,
            onSubmitted: (_) => _requestLoginCode(),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Enter your mobile number and we will email a one-time code to the '
            'address registered against it. No password needed.',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.xl),
          PrimaryButton(
            label: 'Email me a code',
            icon: Icons.mark_email_unread_outlined,
            isLoading: _isRequestingOtp,
            onPressed: isBusy ? null : _requestLoginCode,
          ),

          // The inline alternative: keep the customer on this screen and show
          // the code boxes here, rather than pushing the dedicated OTP screen.
          if (_manualChallenge == null)
            Align(
              alignment: Alignment.center,
              child: Padding(
                padding: const EdgeInsets.only(top: AppSpacing.sm),
                child: TextButton.icon(
                  onPressed: isBusy ? null : _requestManualCode,
                  icon: const Icon(Icons.password_rounded, size: 18),
                  label: Text(
                    _isRequestingManualOtp
                        ? 'Sending'
                        : 'Enter the code on this screen',
                  ),
                ),
              ),
            )
          else
            _buildManualOtpPanel(_manualChallenge!),
        ],
      ),
    );
  }

  /// The manual panel: the code itself where the server disclosed it, the box
  /// to type it into, and the button that signs in - no navigation involved.
  Widget _buildManualOtpPanel(OtpChallenge challenge) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: AppSpacing.xl),
        Divider(color: theme.colorScheme.outlineVariant, height: 1),
        const SizedBox(height: AppSpacing.lg),

        Row(
          children: [
            Expanded(
              child: Text(
                'Enter the $_codeLength-digit code',
                style: theme.textTheme.titleMedium,
              ),
            ),
            TextButton(
              onPressed: _isVerifyingManualOtp ? null : _closeManualPanel,
              child: const Text('Cancel'),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),

        if (challenge.isDevelopmentCode) ...[
          // The server returns the code only when its delivery provider is
          // mocked and it is not in production - the default for a local
          // backend, which is why this needs no configuration. On a real
          // deployment this branch never runs.
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: AppColors.warning.withValues(
                alpha: theme.brightness == Brightness.dark ? 0.14 : 0.09,
              ),
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(
                color: AppColors.warning.withValues(alpha: 0.3),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.construction_rounded,
                      size: 18,
                      color: AppColors.warning,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        'Testing mode - temporary code',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: AppColors.warning,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                // Selectable so the code can be copied out for another client.
                SelectableText(
                  challenge.devOtp!,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: 6,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  _manualCodeController.text == challenge.devOtp
                      ? 'Delivery is mocked on the server, so the code is shown '
                            'here instead of being sent. It is already filled in '
                            'below.'
                      : 'Delivery is mocked on the server, so the code is shown '
                            'here instead of being sent. Type it into the boxes '
                            'below, or fill it in again.',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpacing.xs),
                // A toggle rather than a one-way "fill it in", because typing
                // the code by hand is itself a thing worth testing: the
                // auto-fill path never exercises the keypad, the per-digit
                // boxes or the verify-on-last-digit behaviour a real customer
                // goes through.
                TextButton(
                  onPressed: _isVerifyingManualOtp
                      ? null
                      : () {
                          final filled =
                              _manualCodeController.text == challenge.devOtp;
                          setState(() {
                            if (filled) {
                              _manualCodeController.clear();
                            } else {
                              _manualCodeController.text = challenge.devOtp!;
                            }
                            _manualCodeError = null;
                          });
                          if (filled) _manualFocusNode.requestFocus();
                        },
                  child: Text(
                    _manualCodeController.text == challenge.devOtp
                        ? 'Clear and type it myself'
                        : 'Fill it in again',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ] else ...[
          AppBanner(
            icon: Icons.mark_email_unread_outlined,
            message:
                'This code was delivered for real, so it cannot be shown here. '
                'Check ${challenge.deliveredTo ?? challenge.maskedDestination} '
                'and type it in below.',
          ),
          const SizedBox(height: AppSpacing.lg),
        ],

        OtpInput(
          controller: _manualCodeController,
          focusNode: _manualFocusNode,
          length: _codeLength,
          hasError: _manualCodeError != null,
          enabled: !_isVerifyingManualOtp,
          onChanged: (value) {
            // setState rather than a null check, so the "fill it in again"
            // affordance above tracks what is actually in the field.
            setState(() => _manualCodeError = null);
            // Verify as soon as the last digit lands, as on the OTP screen -
            // nobody wants to reach for a button after typing a full code.
            if (value.length == _codeLength) _verifyManualCode();
          },
        ),

        if (_manualCodeError != null) ...[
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
                  _manualCodeError!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ),
            ],
          ),
        ],

        const SizedBox(height: AppSpacing.xl),

        if (_manualExpiresIn > 0)
          Text(
            'This code expires in ${Formatters.countdown(_manualExpiresIn)}.',
            style: theme.textTheme.bodySmall,
          )
        else
          Text(
            'This code has expired. Request a new one.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),

        const SizedBox(height: AppSpacing.xl),

        PrimaryButton(
          label: 'Verify and sign in',
          icon: Icons.login_rounded,
          isLoading: _isVerifyingManualOtp,
          onPressed: _isVerifyingManualOtp ? null : _verifyManualCode,
        ),

        const SizedBox(height: AppSpacing.md),

        Center(
          child: _manualResendIn > 0
              ? Text(
                  'Resend available in ${Formatters.countdown(_manualResendIn)}',
                  style: theme.textTheme.bodySmall,
                )
              : TextButton.icon(
                  onPressed: _isRequestingManualOtp || _isVerifyingManualOtp
                      ? null
                      : _requestManualCode,
                  icon: _isRequestingManualOtp
                      ? const SizedBox(
                          height: 15,
                          width: 15,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.refresh_rounded, size: 18),
                  label: Text(
                    _isRequestingManualOtp ? 'Sending' : 'Resend code',
                  ),
                ),
        ),
      ],
    );
  }
}
