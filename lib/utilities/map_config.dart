/// Shared CartoDB "light" basemap config, so the tile source lives in one place.
class MapConfig {
  MapConfig._();

  static const tileUrl =
      'https://{s}.basemaps.cartocdn.com/light_all/{z}/{x}/{y}.png';
  static const tileSubdomains = ['a', 'b', 'c', 'd'];
  static const userAgentPackageName = 'com.example.softwarefornature';
}
