import 'dart:io';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart';
import 'package:http/retry.dart';

// CartoDB "light" basemap config, kept in one place
class MapConfig {
  MapConfig._();

  static const tileUrl =
      'https://{s}.basemaps.cartocdn.com/light_all/{z}/{x}/{y}.png';
  static const tileSubdomains = ['a', 'b', 'c', 'd'];
  static const userAgentPackageName = 'com.example.softwarefornature';

  // the default provider only retries on HTTP 503, so connection-level errors
  // (e.g. Windows errno 121) fail the tile. retry those too, with a backoff.
  // returns a fresh instance each call since it closes its client on dispose.
  static NetworkTileProvider tileProvider() => NetworkTileProvider(
    httpClient: RetryClient(
      Client(),
      retries: 4,
      when: (response) => response.statusCode == 503,
      whenError: (error, _) =>
          error is SocketException || error is ClientException,
      delay: (retryCount) => Duration(milliseconds: 200 * (1 << retryCount)),
    ),
  );
}
