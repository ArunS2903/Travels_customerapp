import 'package:shared_preferences/shared_preferences.dart';

/// Device-level preferences for onboarding and appearance.
class PrefsStore {
  PrefsStore(this._prefs);

  final SharedPreferences _prefs;

  static Future<PrefsStore> create() async => PrefsStore(await SharedPreferences.getInstance());

  static const _onboardingSeenKey = 'onboarding.seen';
  static const _recentDestinationsKey = 'home.recent_destinations';
  static const _lastPaymentMethodKey = 'booking.last_payment_method';
  static const _themeModeKey = 'app.theme_mode';

  bool get hasSeenOnboarding => _prefs.getBool(_onboardingSeenKey) ?? false;

  Future<void> setOnboardingSeen() => _prefs.setBool(_onboardingSeenKey, true);

  /// Stored theme preference: `'system'`, `'light'`, or `'dark'`.
  String get themeMode => _prefs.getString(_themeModeKey) ?? 'system';

  Future<void> setThemeMode(String mode) => _prefs.setString(_themeModeKey, mode);

  /// Called on sign-out. Onboarding stays seen - it is about the app, not the
  /// account - but anything resembling the customer's history is cleared.
  Future<void> clearPersonalData() async {
    await _prefs.remove(_recentDestinationsKey);
    await _prefs.remove(_lastPaymentMethodKey);
  }
}
