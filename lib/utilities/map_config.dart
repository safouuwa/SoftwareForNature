/// Shared configuration for the CartoDB "light" basemap used by every map in
/// the app, so the tile source only has to be changed in one place.
class MapConfig {
  MapConfig._();

  static const tileUrl =
      'https://{s}.basemaps.cartocdn.com/light_all/{z}/{x}/{y}.png';
  static const tileSubdomains = ['a', 'b', 'c', 'd'];
  static const userAgentPackageName = 'com.example.softwarefornature';
}
