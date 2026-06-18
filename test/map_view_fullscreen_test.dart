import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import 'package:softwarefornature/controllers/controllers.dart';
import 'package:softwarefornature/views/map_view.dart';

/// Regression test for the flutter_map `constrain(camera) == camera` assertion
/// that fired on the map when the window grew (e.g. going fullscreen).
///
/// Growing the viewport raises the derived minZoom and forces a zoom-out. If
/// the camera is left off-center it gets clamped to the edge of the (now tiny)
/// valid range, where the unproject/project round-trip rounds back outside the
/// CameraConstraint.contain bounds and flutter_map asserts. MapView must keep
/// the camera strictly inside the constraint as the viewport changes.
///
/// The TileLayer fetches tiles over HTTP; under the test binding those fail
/// with status 400, so we swallow those ClientExceptions and forward every
/// other error to the default handler — meaning the constraint assertion (if
/// it reappears) fails this test with flutter_map's own message.
void main() {
  testWidgets('resizing the map to a large/tall viewport keeps the camera '
      'inside the flutter_map cameraConstraint', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final previousOnError = FlutterError.onError;
    FlutterError.onError = (details) {
      if (details.exception.toString().contains('ClientException')) return;
      previousOnError?.call(details);
    };
    addTearDown(() => FlutterError.onError = previousOnError);

    final controller = MainController();

    Widget app() => MaterialApp(
          home: ChangeNotifierProvider<MainController>.value(
            value: controller,
            child: Scaffold(body: MapView(mainController: controller)),
          ),
        );

    Future<void> pumpAt(Size size) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      await tester.pump();
      // Run the post-frame minZoom/camera update, then let the rebuild apply
      // the new MapOptions (this is where flutter_map's setOptions asserts).
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
    }

    // Start small, like a non-maximized window.
    tester.view.physicalSize = const Size(640, 480);
    tester.view.devicePixelRatio = 1.0;
    await tester.pumpWidget(app());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    // Pan the camera off-center and zoomed out. When the viewport then grows,
    // the forced zoom-out clamps this off-center camera to the very edge of the
    // valid range — the fragile spot the fix targets. A centered camera would
    // never exercise it.
    controller.flutterMapController.move(const LatLng(80, 170), 2.3);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    await pumpAt(const Size(2560, 1440)); // wide fullscreen
    await pumpAt(const Size(1080, 2400)); // tall (height-binding case)
    await pumpAt(const Size(640, 480)); // shrink back down

    expect(find.byType(MapView), findsOneWidget);
  });
}
