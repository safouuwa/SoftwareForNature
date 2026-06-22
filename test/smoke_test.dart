import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:softwarefornature/controllers/controllers.dart';
import 'package:softwarefornature/views/views.dart';
import 'package:softwarefornature/widgets/widgets.dart';

import 'support/fake_image_http.dart';
import 'support/test_doubles.dart';


Widget _host(
  Widget child, {
  required MainController controller,
  required ReportController reportController,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<MainController>.value(value: controller),
      ChangeNotifierProvider<ReportController>.value(value: reportController),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  // Keep map tile fetches from failing/leaking across tests.
  useFakeImageNetwork();

  // Desktop-sized surface so the toolbar and report use their wide layouts.
  void useWideSurface(WidgetTester tester) {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
  }

  testWidgets('Home screen builds map, timeline and toolbar together',
      (tester) async {
    useWideSurface(tester);
    final controller = buildMainController();
    final reportController = buildReportController();
    addTearDown(controller.dispose);
    addTearDown(reportController.dispose);

    await tester.pumpWidget(_host(
      const MainView(),
      controller: controller,
      reportController: reportController,
    ));
    // Let the controllers' async loads finish; avoid pumpAndSettle because the
    // map keeps scheduling tile work that never fully settles.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(tester.takeException(), isNull);
    expect(find.byType(TopBarView), findsOneWidget);
    expect(find.byType(MapView), findsOneWidget);
    expect(find.byType(TimelineView), findsOneWidget);
  });

  testWidgets('Timeline renders a lane per seeded category', (tester) async {
    useWideSurface(tester);
    final controller = buildMainController();
    final reportController = buildReportController();
    addTearDown(controller.dispose);
    addTearDown(reportController.dispose);

    await tester.pumpWidget(_host(
      TimelineView(mainController: controller),
      controller: controller,
      reportController: reportController,
    ));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.byType(TimelineLane), findsWidgets);
    expect(find.text('Vulcanic'), findsWidgets);
  });

  testWidgets('Filter dialog applies a group filter from the toolbar',
      (tester) async {
    useWideSurface(tester);
    final controller = buildMainController();
    final reportController = buildReportController();
    addTearDown(controller.dispose);
    addTearDown(reportController.dispose);

    await tester.pumpWidget(_host(
      TopBarView(mainController: controller),
      controller: controller,
      reportController: reportController,
    ));
    await tester.pump();

    // Open the dialog, select a group and confirm.
    await tester.tap(find.text('Filters'));
    await tester.pumpAndSettle();
    expect(find.text('Filters'), findsWidgets); // dialog title is shown

    await tester.tap(find.text('Volcanology'));
    await tester.pump();
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(controller.hasActiveFilters, isTrue);
    expect(controller.filterGroupIds, contains(1));
    // Only the two Volcanology events remain visible.
    expect(controller.events.map((e) => e.groupId), everyElement(equals(1)));
  });

  testWidgets('Filters open as a bottom sheet on a phone-width screen',
      (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final controller = buildMainController();
    final reportController = buildReportController();
    addTearDown(controller.dispose);
    addTearDown(reportController.dispose);

    await tester.pumpWidget(_host(
      TopBarView(mainController: controller),
      controller: controller,
      reportController: reportController,
    ));
    await tester.pump();

    await tester.tap(find.text('Filters'));
    await tester.pumpAndSettle();

    // It is a bottom sheet (not a centered dialog) on phones.
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.byType(Dialog), findsNothing);

    await tester.tap(find.text('Volcanology'));
    await tester.pump();
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(controller.filterGroupIds, contains(1));
  });

  testWidgets('Toolbar search narrows the visible events', (tester) async {
    useWideSurface(tester);
    final controller = buildMainController();
    final reportController = buildReportController();
    addTearDown(controller.dispose);
    addTearDown(reportController.dispose);

    await tester.pumpWidget(_host(
      TopBarView(mainController: controller),
      controller: controller,
      reportController: reportController,
    ));
    await tester.pump();

    await tester.enterText(find.byType(TextField), 'Yellowstone');
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(controller.events, hasLength(1));
    expect(controller.events.single.title, contains('Yellowstone'));
  });

  testWidgets('Groups side sheet opens and lists seeded groups',
      (tester) async {
    useWideSurface(tester);
    final controller = buildMainController();
    final reportController = buildReportController();
    addTearDown(controller.dispose);
    addTearDown(reportController.dispose);

    late BuildContext sheetContext;
    await tester.pumpWidget(_host(
      Builder(builder: (context) {
        sheetContext = context;
        return const SizedBox.expand();
      }),
      controller: controller,
      reportController: reportController,
    ));
    await tester.pump();

    showGroupSideSheet(sheetContext);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Manage Groups'), findsOneWidget);
    expect(find.text('Volcanology'), findsWidgets);
  });

  testWidgets('Create Event side sheet opens with its form', (tester) async {
    useWideSurface(tester);
    final controller = buildMainController();
    final reportController = buildReportController();
    addTearDown(controller.dispose);
    addTearDown(reportController.dispose);

    late BuildContext sheetContext;
    await tester.pumpWidget(_host(
      Builder(builder: (context) {
        sheetContext = context;
        return const SizedBox.expand();
      }),
      controller: controller,
      reportController: reportController,
    ));
    await tester.pump();

    showEventSideSheet(sheetContext);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Create Event'), findsWidgets);
  });

  testWidgets('Event details banner shows the category icon when no photo',
      (tester) async {
    useWideSurface(tester);
    final controller = buildMainController();
    final reportController = buildReportController();
    addTearDown(controller.dispose);
    addTearDown(reportController.dispose);

    // Seed event 1 (Vulcanic category) has no media path.
    final event = seedEvents.first;
    await tester.pumpWidget(_host(
      EventDetailsPanel(event: event),
      controller: controller,
      reportController: reportController,
    ));
    await tester.pump(); // let the controller load its reference data
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('Etna Lava Flow'), findsWidgets);
    expect(find.text('Vulcanic'), findsWidgets);

    // The banner falls back to the category's own icon asset.
    final banner = tester.widget<Image>(find.byType(Image));
    expect(banner.image, isA<AssetImage>());
    expect(
      (banner.image as AssetImage).assetName,
      seedCategories.first.iconPath,
    );
  });

  testWidgets('Report screen opens and pages forward', (tester) async {
    useWideSurface(tester);
    final controller = buildMainController();
    final reportController = buildReportController();
    addTearDown(controller.dispose);
    addTearDown(reportController.dispose);

    await tester.pumpWidget(MaterialApp(
      home: ReportView(
        controller: controller,
        reportController: reportController,
      ),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(tester.takeException(), isNull);
    expect(find.text('Report content:'), findsOneWidget);

    // Major functionality: advance to the next report page.
    expect(reportController.pageIndex, 0);
    await tester.tap(find.byTooltip('Next page'));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(reportController.pageIndex, 1);
  });
}
