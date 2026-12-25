abstract final class AppConstants {
  static const String appName = 'FARMPik';
  static const String backendBaseUrl = String.fromEnvironment(
    'FARMPik_API_URL',
    defaultValue: 'https://farmpik.onrender.com',
  );
  static const Duration requestTimeout = Duration(seconds: 120);
}
