abstract final class MapConfig {
  static const styleUrl = 'https://tiles.openfreemap.org/styles/liberty';
  static const valhallaApiUrl = String.fromEnvironment(
    'VALHALLA_API_URL',
    defaultValue: '',
  );
  static const routeColors = <String>['#167A4A', '#2878C8', '#E98735'];
  static const routeLoadTimeout = Duration(seconds: 25);
}
