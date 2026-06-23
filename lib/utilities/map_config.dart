import 'dart:io';

import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart';
import 'package:http/retry.dart';

/// Shared CartoDB "light" basemap config, so the tile source lives in one place.
class MapConfig {
  MapConfig._();

  static const tileUrl =
      'https://{s}.basemaps.cartocdn.com/light_all/{z}/{x}/{y}.png';
  static const tileSubdomains = ['a', 'b', 'c', 'd'];
  static const userAgentPackageName = 'com.example.softwarefornature';

  /// Builds a tile provider that retries transient network failures.
  ///
  /// flutter_map's default [NetworkTileProvider] wraps requests in a
  /// [RetryClient] that only retries on HTTP 503, so connection-level errors
  /// (e.g. Windows "semaphore timeout period has expired", errno 121, which
  /// surface as [SocketException]/[ClientException]) bubble straight up and the
  /// tile fails to load. This retries those too, with a short backoff.
  ///
  /// Returns a fresh instance each call because the provider owns its HTTP
  /// client and closes it when the [TileLayer] is disposed.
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
