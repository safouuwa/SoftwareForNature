import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:softwarefornature/controllers/controllers.dart';
import 'package:softwarefornature/domain/repositories/category_repository.dart';
import 'package:softwarefornature/domain/repositories/group_repository.dart';
import 'package:softwarefornature/models/models.dart';
import 'package:softwarefornature/views/views.dart';
import 'package:softwarefornature/widgets/widgets.dart';

class ReportController extends ChangeNotifier {
  ReportController(this._categoryRepo, this._groupRepo) {
    for (final c in allReportCriteria) {
      selectedIds.add(c.id);
      if (selectedIds.length == 5) break;
    }
    loadReferenceData();
  }

  final CategoryRepository _categoryRepo;
  final GroupRepository _groupRepo;

  final Map<int, Category> _categoriesById = {};
  final Map<int, Group> _groupsById = {};

  bool _referenceDataLoaded = false;
  bool get referenceDataLoaded => _referenceDataLoaded;

  Future<void> loadReferenceData() async {
    final categories = await _categoryRepo.getAll();
    final groups = await _groupRepo.getAll();
    _categoriesById
      ..clear()
      ..addEntries(categories.map((c) => MapEntry(c.id, c)));
    _groupsById
      ..clear()
      ..addEntries(groups.map((g) => MapEntry(g.id, g)));
    _referenceDataLoaded = true;
    notifyListeners();
  }

  Set<String> selectedIds = {};

  String selectedFormat = '.PDF';

  int pageIndex = 0;

  void setSelectedFormat(String format) {
    if (selectedFormat == format) return;
    selectedFormat = format;
    notifyListeners();
  }

  void notify() => notifyListeners();

  void setPageIndex(int index) {
    if (pageIndex == index) return;
    pageIndex = index;
    notifyListeners();
  }

  List<ReportCriterion> chosenCriteria(){
    List<ReportCriterion> x = [];
    for (final i in selectedIds) {
      x.add(allReportCriteria.where((y) => i == y.id).first);
    }
    return x;
  }

  List<ReportCriterion> get allReportCriteria => [
    ReportCriterion(
      id: 'freq_per_location',
      title: 'Frequency of events per location',
      includedByDefault: true,
      buildSection: buildLocationFrequencySection,
    ),
    ReportCriterion(
      id: 'freq_per_category',
      title: 'Frequency of events per category',
      includedByDefault: true,
      buildSection: buildCategoryFrequencySection,
    ),
    ReportCriterion(
      id: 'activity_over_time',
      title: 'Activity over time',
      includedByDefault: true,
      buildSection: buildActivityOverTimeSection,
    ),
    ReportCriterion(
      id: 'avg_duration_per_category',
      title: 'Average duration per category',
      includedByDefault: true,
      buildSection: buildAverageDurationSection,
    ),
    ReportCriterion(
      id: 'events_per_group',
      title: 'Events per group',
      includedByDefault: true,
      buildSection: buildEventsPerGroupSection,
    ),

    // additional criteria
    ReportCriterion(
      id: 'geographic_spread',
      title: 'Geographic distribution',
      includedByDefault: false,
      buildSection: buildGeographicSpreadSection,
    ),
    ReportCriterion(
      id: 'duration_summary',
      title: 'Duration summary',
      includedByDefault: false,
      buildSection: buildDurationSummarySection,
    ),
    ReportCriterion(
      id: 'concurrent_peaks',
      title: 'Concurrent activity',
      includedByDefault: false,
      buildSection: buildConcurrentActivitySection,
    ),
    ReportCriterion(
      id: 'category_by_group',
      title: 'Category breakdown per group',
      includedByDefault: false,
      buildSection: buildCategoryByGroupSection,
    ),
    ReportCriterion(
      id: 'notable_events',
      title: 'Longest events',
      includedByDefault: false,
      buildSection: buildLongestEventsSection,
    ),
  ];

  List<ReportCriterion> get baseReportCriteria => allReportCriteria
      .where((criterion) => criterion.includedByDefault)
      .toList();

  Set<String> get baseReportCriterionIds =>
      baseReportCriteria.map((criterion) => criterion.id).toSet();

  ReportData buildReportData(MainController controller) {
    return ReportData(
      events: controller.currentEventsInView(),
      range: controller.baseTimeView,
      categoriesById: _categoriesById,
      groupsById: _groupsById,
      colorForEvent: (event) {
        final group = controller.getGroupForEvent(event);
        if (group == null) return chartPalette.first;
        return group.color;
      },
    );
  }

  List<ReportSection> generateReport(
    MainController controller, {
    Set<String>? includedIds,
  }) {
    final data = buildReportData(controller);
    final ids = includedIds ?? baseReportCriterionIds;
    return [
      for (final criterion in allReportCriteria)
        if (ids.contains(criterion.id)) criterion.buildSection(data),
    ];
  }

  ReportSection buildLocationFrequencySection(ReportData data) {
    final groups = data.groupByKey(
      (event) => '${event.lat}, ${event.lng}',
    );
    final entries = groups.entries.toList()
      ..sort((a, b) => b.value.length.compareTo(a.value.length));
    return ReportSection(
      id: 'freq_per_location',
      title: 'Frequency of events per location',
      builder: (context) => BarChartCard(
        yAxisLabel: 'Events',
        bars: [
          for (var i = 0; i < entries.length; i++)
            ChartBar(
              label: entries[i].key,
              value: entries[i].value.length.toDouble(),
              color: paletteColor(i),
            ),
        ],
      ),
    );
  }

  ReportSection buildCategoryFrequencySection(ReportData data) {
    final groups = data.groupByKey((event) => data.categoryName(event));
    final entries = groups.entries.toList()
      ..sort((a, b) => b.value.length.compareTo(a.value.length));
    return ReportSection(
      id: 'freq_per_category',
      title: 'Frequency of events per category',
      builder: (context) => PieChartCard(
        slices: [
          for (var i = 0; i < entries.length; i++)
            ChartSlice(
              label: entries[i].key,
              value: entries[i].value.length.toDouble(),
              color: paletteColor(i),
            ),
        ],
      ),
    );
  }

  ReportSection buildActivityOverTimeSection(ReportData data) {
    const bucketCount = 8;
    final totalMilliseconds = data.range.duration.inMilliseconds.clamp(
      1,
      1 << 62,
    );
    final counts = List<int>.filled(bucketCount, 0);

    for (final event in data.events) {
      final offset = event.startdate
          .difference(data.range.start)
          .inMilliseconds;
      final bucketIndex = ((offset / totalMilliseconds) * bucketCount)
          .floor()
          .clamp(0, bucketCount - 1);
      counts[bucketIndex]++;
    }

    String labelForBucket(int index) {
      final time = data.range.start.add(
        Duration(
          milliseconds: (totalMilliseconds * index / bucketCount).round(),
        ),
      );
      return formatAxisDate(time, data.range.duration);
    }

    return ReportSection(
      id: 'activity_over_time',
      title: 'Activity over time',
      builder: (context) => BarChartCard(
        yAxisLabel: 'Events started',
        rotateLabels: true,
        bars: [
          for (var i = 0; i < bucketCount; i++)
            ChartBar(
              label: labelForBucket(i),
              value: counts[i].toDouble(),
              color: paletteColor(0),
            ),
        ],
      ),
    );
  }

  ReportSection buildAverageDurationSection(ReportData data) {
    final groups = data.groupByKey((event) => data.categoryName(event));
    final entries = groups.entries.map((entry) {
      final totalMinutes = entry.value
          .map((event) => data.durationOf(event).inMinutes)
          .fold<int>(0, (sum, minutes) => sum + minutes);
      final averageHours = totalMinutes / entry.value.length / 60.0;
      return MapEntry(entry.key, averageHours);
    }).toList()..sort((a, b) => b.value.compareTo(a.value));

    return ReportSection(
      id: 'avg_duration_per_category',
      title: 'Average duration per category',
      builder: (context) => BarChartCard(
        yAxisLabel: 'Avg hours',
        bars: [
          for (var i = 0; i < entries.length; i++)
            ChartBar(
              label: entries[i].key,
              value: entries[i].value,
              color: paletteColor(i),
            ),
        ],
      ),
    );
  }

  ReportSection buildEventsPerGroupSection(ReportData data) {
    final groups = data.groupByKey((event) => data.groupName(event));
    final entries = groups.entries.toList()
      ..sort((a, b) => b.value.length.compareTo(a.value.length));
    return ReportSection(
      id: 'events_per_group',
      title: 'Events per group',
      builder: (context) => BarChartCard(
        yAxisLabel: 'Events',
        bars: [
          for (final entry in entries)
            ChartBar(
              label: entry.key,
              value: entry.value.length.toDouble(),
              color: data.colorForEvent(entry.value.first),
            ),
        ],
      ),
    );
  }

  ReportSection buildGeographicSpreadSection(ReportData data) {
    final groups = data.groupByKey(
      (event) => '${event.lat}, ${event.lng}',
    );
    final rows = groups.entries.toList()
      ..sort((a, b) => b.value.length.compareTo(a.value.length));
    return ReportSection(
      id: 'geographic_spread',
      title: 'Geographic distribution',
      builder: (context) => TableCard(
        headers: const ['Location (lat, lng)', 'Events'],
        rows: [
          for (final row in rows) [row.key, row.value.length.toString()],
        ],
      ),
    );
  }

  ReportSection buildDurationSummarySection(ReportData data) {
    final durations = data.events.map(data.durationOf).toList();
    final totalMinutes = durations.fold<int>(
      0,
      (sum, duration) => sum + duration.inMinutes,
    );
    final averageMinutes = durations.isEmpty
        ? 0
        : totalMinutes / durations.length;
    final longest = durations.isEmpty
        ? Duration.zero
        : durations.reduce((a, b) => a > b ? a : b);
    final shortest = durations.isEmpty
        ? Duration.zero
        : durations.reduce((a, b) => a < b ? a : b);

    return ReportSection(
      id: 'duration_summary',
      title: 'Duration summary',
      builder: (context) => StatGridCard(
        stats: [
          StatItem('Events', data.events.length.toString()),
          StatItem('Total', formatDuration(Duration(minutes: totalMinutes))),
          StatItem(
            'Average',
            formatDuration(Duration(minutes: averageMinutes.round())),
          ),
          StatItem('Longest', formatDuration(longest)),
          StatItem('Shortest', formatDuration(shortest)),
        ],
      ),
    );
  }

  ReportSection buildConcurrentActivitySection(ReportData data) {
    const sampleCount = 24;
    final totalMilliseconds = data.range.duration.inMilliseconds.clamp(
      1,
      1 << 62,
    );
    final points = <FlSpot>[];

    for (var i = 0; i < sampleCount; i++) {
      final moment = data.range.start.add(
        Duration(
          milliseconds: (totalMilliseconds * i / (sampleCount - 1)).round(),
        ),
      );
      final activeCount = data.events.where((event) {
        final start = event.startdate;
        final end = event.enddate;
        return !start.isAfter(moment) && !end.isBefore(moment);
      }).length;
      points.add(FlSpot(i.toDouble(), activeCount.toDouble()));
    }

    return ReportSection(
      id: 'concurrent_peaks',
      title: 'Concurrent activity',
      builder: (context) => LineChartCard(spots: points),
    );
  }

  ReportSection buildCategoryByGroupSection(ReportData data) {
    final groups = data.groupByKey((event) => data.groupName(event));
    final categories = data.events
        .map((event) => data.categoryName(event))
        .toSet()
        .toList();

    final headers = ['Group', ...categories, 'Total'];
    final rows = <List<String>>[];
    for (final entry in groups.entries) {
      final countsPerCategory = [
        for (final category in categories)
          entry.value
              .where((event) => data.categoryName(event) == category)
              .length,
      ];
      rows.add([
        entry.key,
        ...countsPerCategory.map((count) => count.toString()),
        entry.value.length.toString(),
      ]);
    }

    return ReportSection(
      id: 'category_by_group',
      title: 'Category breakdown per group',
      builder: (context) => TableCard(headers: headers, rows: rows),
    );
  }

  ReportSection buildLongestEventsSection(ReportData data) {
    final sortedByDuration = [...data.events]
      ..sort((a, b) => data.durationOf(b).compareTo(data.durationOf(a)));
    final longestEvents = sortedByDuration.take(8).toList();

    return ReportSection(
      id: 'notable_events',
      title: 'Longest events',
      builder: (context) => TableCard(
        headers: const ['Event', 'Category', 'Duration'],
        rows: [
          for (final event in longestEvents)
            [
              event.title,
              data.categoryName(event),
              formatDuration(data.durationOf(event)),
            ],
        ],
      ),
    );
  }
}

//criteria builder classes
class ReportData {
  ReportData({
    required this.events,
    required this.range,
    required this.colorForEvent,
    required this.categoriesById,
    required this.groupsById,
  });

  final List<Event> events;
  final DateTimeRange range;
  final Color Function(Event event) colorForEvent;
  final Map<int, Category> categoriesById;
  final Map<int, Group> groupsById;


  Duration durationOf(Event event) =>
      event.enddate.difference(event.startdate);

  String categoryName(Event event) =>
      categoriesById[event.categoryId]?.name ?? 'Category ${event.categoryId}';

  String groupName(Event event) =>
      groupsById[event.groupId]?.name ?? 'Group ${event.groupId}';


  Map<String, List<Event>> groupByKey(
    String Function(Event event) keyForEvent,
  ) {
    final groups = <String, List<Event>>{};
    for (final event in events) {
      final key = keyForEvent(event);
      groups.putIfAbsent(key, () => []).add(event);
    }
    return groups;
  }
}

class ReportCriterion {
  const ReportCriterion({
    required this.id,
    required this.title,
    required this.includedByDefault,
    required this.buildSection,
  });

  final String id;
  final String title;
  final bool includedByDefault;
  final ReportSection Function(ReportData data) buildSection;
}
