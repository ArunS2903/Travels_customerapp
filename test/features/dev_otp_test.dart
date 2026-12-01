import 'package:flutter_test/flutter_test.dart';

import 'package:customer_app/core/config/app_config.dart';
import 'package:customer_app/features/authentication/models/auth_session.dart';

/// The client half of the development-only OTP affordance.
///
/// The server decides whether to send `devOtp` at all; these tests pin down
/// what this app does with it when it arrives, and that the Developer Mode
/// banner's one input - [OtpChallenge.isDevelopmentCode] - cannot be true in a
/// build that ships.
void main() {
  Map<String, dynamic> challengeJson({String? devOtp, String channel = 'sms'}) => {
        'maskedDestination': '+91••••••77',
        'deliveryChannel': channel,
        'deliveredTo': channel == 'email' ? 'de••••@example.com' : '+91••••••77',
        'expiresInSeconds': 300,
        'resendInSeconds': 30,
        if (devOtp != null) 'devOtp': devOtp,
      };

  group('OtpChallenge development code', () {
    test('a mocked server response carries the code into the banner', () {
      final challenge = OtpChallenge.fromJson(challengeJson(devOtp: '123456'));

      // The test suite runs in a debug VM, so the client gate is open and the
      // field survives parsing. This is the path a developer actually sees.
      expect(AppConfig.showDevelopmentOtp, isTrue);
      expect(challenge.devOtp, '123456');
      expect(challenge.isDevelopmentCode, isTrue);
    });

    test('a real delivery leaves nothing for the banner to show', () {
      final challenge = OtpChallenge.fromJson(challengeJson());

      expect(challenge.devOtp, isNull);
      expect(challenge.isDevelopmentCode, isFalse);
      // The screen still knows where the code went, so it can say so.
      expect(challenge.maskedDestination, '+91••••••77');
      expect(challenge.wasEmailed, isFalse);
    });

    test('an empty devOtp is not treated as a code', () {
      // A server that sends the key but no value must not produce a banner
      // offering to fill the field with nothing.
      final challenge = OtpChallenge.fromJson(challengeJson(devOtp: ''));

      expect(challenge.isDevelopmentCode, isFalse);
    });

    test('the banner gate is tied to the build mode, not to configuration', () {
      // `showDevelopmentOtp` is the negation of the release-mode constant and
      // nothing else: no --dart-define, server flag or saved preference can
      // open it in a release binary. If this ever becomes configurable, the
      // promise that a shipped app cannot display a live code goes with it.
      expect(AppConfig.showDevelopmentOtp, !AppConfig.isReleaseBuild);
    });

    test('the delivery channel is reported independently of the code', () {
      final emailed = OtpChallenge.fromJson(
        challengeJson(devOtp: '654321', channel: 'email'),
      );

      // Both facts matter at once: the customer typed a phone number, the code
      // went to an inbox, and in development it is also on screen.
      expect(emailed.wasEmailed, isTrue);
      expect(emailed.deliveredTo, 'de••••@example.com');
      expect(emailed.isDevelopmentCode, isTrue);
    });

    test('defaults cover a server that omits the optional fields', () {
      final challenge = OtpChallenge.fromJson({'maskedDestination': '+91••••••77'});

      expect(challenge.expiresInSeconds, 300);
      expect(challenge.resendInSeconds, 30);
      expect(challenge.deliveryChannel, 'sms');
      expect(challenge.isDevelopmentCode, isFalse);
    });
  });
}
