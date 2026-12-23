class AppConfig {
  AppConfig._();

  // Configurable at compile time via --dart-define=API_BASE_URL=https://your-api.com
  // Defaults to an https URL in production; use --dart-define=API_BASE_URL=http://... for local dev
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://aurafits.arminfo.in',
  );

  // Android ("installed") OAuth 2.0 Client ID from project e-ranker-518604.
  static const String googleAndroidClientId =
      '431020467300-asf3kqlv2ci957dv5vs5lq2t8emg8df3.apps.googleusercontent.com';

  // Optional Web OAuth 2.0 Client ID (required only when requesting an ID token via serverClientId).
  static const String googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    defaultValue: '',
  );

  static const String appName = 'E-Ranker';
  static const String appVersion = '1.0.2';
  static const String clientHeaderValue = 'mobile';
  static const String supportEmail = 'armssinfotect@gmail.com';
}
