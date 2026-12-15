class AppConfig {
  AppConfig._();

  // Configurable at compile time via --dart-define=API_BASE_URL=https://your-api.com
  // Defaults to an https URL in production; use --dart-define=API_BASE_URL=http://... for local dev
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://aurafits.arminfo.in',
  );

  static const String googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    defaultValue:
        '91550463965-9i2ifkpmp9821jtt8dsjg2l8l78l6h72.apps.googleusercontent.com',
  );

  static const String appName = 'E-Ranker';
  static const String appVersion = '1.0.1';
  static const String clientHeaderValue = 'mobile';
  static const String supportEmail = 'armssinfotect@gmail.com';
}
