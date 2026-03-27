abstract class AppConstants {
  // App info
  static const appName = 'EBOL';
  static const appVersion = '1.0.0';

  // Layout
  static const defaultPadding = 16.0;
  static const largePadding = 24.0;
  static const smallPadding = 8.0;

  static const defaultBorderRadius = 12.0;
  static const largeBorderRadius = 16.0;
  static const roundedBorderRadius = 100.0;

  // Animation durations
  static const shortDuration = Duration(milliseconds: 150);
  static const defaultDuration = Duration(milliseconds: 300);
  static const longDuration = Duration(milliseconds: 500);

  // Storage keys
  static const keyOnboardingComplete = 'onboarding_complete';
  static const keyAuthToken = 'auth_token';
  static const keyUserId = 'user_id';
}
