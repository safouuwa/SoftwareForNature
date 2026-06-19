import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:softwarefornature/views/views.dart';

// criteria builder
class ReportData {
  ReportData({
    required this.events,
    required this.range,
    required this.colorForEvent,
  });

  final List<Map<String, String>> events;
  final DateTimeRange range;
  final Color Function(Map<String, String> event) colorForEvent;


  DateTime startDateOf(Map<String, String> event) =>
      DateTime.parse(event['StartDate']!);


  DateTime endDateOf(Map<String, String> event) =>
      DateTime.parse(event['EndDate']!);


  Duration durationOf(Map<String, String> event) =>
      endDateOf(event).difference(startDateOf(event));


  Map<String, List<Map<String, String>>> groupByKey(
    String Function(Map<String, String> event) keyForEvent,
  ) {
    final groups = <String, List<Map<String, String>>>{};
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


const List<Color> chartPalette = [
  Color(0xFF1F5C8B), // blue
  Color(0xFFE2792B), // orange
  Color(0xFF4C9A2A), // green
  Color(0xFF8B1F1F), // deep red
  Color(0xFF555555), // grey
  Color(0xFF2B8B8B), // teal
];

Color paletteColor(int index) => chartPalette[index % chartPalette.length];


// helper methods
String formatDuration(Duration duration) {
  if (duration.inMinutes < 60) return '${duration.inMinutes}m';
  if (duration.inHours < 48) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes % 60;
    return minutes == 0 ? '${hours}h' : '${hours}h ${minutes}m';
  }
  if (duration.inDays < 60) return '${duration.inDays}d';
  return '${(duration.inDays / 30).round()}mo';
}

/// Picks an axis label format based on how long the overall window is.
String formatAxisDate(DateTime time, Duration window) {
  String twoDigits(int value) => value.toString().padLeft(2, '0');
  if (window.inDays >= 365) return '${twoDigits(time.month)}/${time.year}';
  if (window.inDays >= 2) return '${twoDigits(time.day)}/${twoDigits(time.month)}';
  return '${twoDigits(time.hour)}:${twoDigits(time.minute)}';
}

// chart widgets from fl_chart
class ChartBar {
  const ChartBar({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final double value;
  final Color color;
}

class BarChartCard extends StatelessWidget {
  const BarChartCard({
    super.key,
    required this.bars,
    required this.yAxisLabel,
    this.rotateLabels = false,
  });

  final List<ChartBar> bars;
  final String yAxisLabel;
  final bool rotateLabels;

  @override
  Widget build(BuildContext context) {
    if (bars.isEmpty) return const EmptyChartMessage();
    final maxValue = bars.map((bar) => bar.value).fold<double>(0, math.max);

    return Padding(
      padding: const EdgeInsets.only(top: 8, right: 8),
      child: BarChart(
        BarChartData(
          maxY: maxValue <= 0 ? 1 : maxValue * 1.2,
          alignment: BarChartAlignment.spaceAround,
          borderData: FlBorderData(show: false),
          gridData: const FlGridData(show: true, drawVerticalLine: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            leftTitles: AxisTitles(
              axisNameWidget: Text(yAxisLabel),
              sideTitles: const SideTitles(showTitles: true, reservedSize: 32),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: rotateLabels ? 48 : 28,
                getTitlesWidget: (value, meta) {
                  final index = value.toInt();
                  if (index < 0 || index >= bars.length) {
                    return const SizedBox.shrink();
                  }
                  final label = bars[index].label;
                  final text = Text(
                    label.length > 10 ? '${label.substring(0, 9)}…' : label,
                    style: const TextStyle(fontSize: 10),
                  );
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: rotateLabels
                        ? Transform.rotate(angle: -0.6, child: text)
                        : text,
                  );
                },
              ),
            ),
          ),
          barGroups: [
            for (var i = 0; i < bars.length; i++)
              BarChartGroupData(
                x: i,
                barRods: [
                  BarChartRodData(
                    toY: bars[i].value,
                    color: bars[i].color,
                    width: 18,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(3),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class ChartSlice {
  const ChartSlice({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final double value;
  final Color color;
}

class PieChartCard extends StatelessWidget {
  const PieChartCard({super.key, required this.slices});

  final List<ChartSlice> slices;

  @override
  Widget build(BuildContext context) {
    if (slices.isEmpty) return const EmptyChartMessage();
    final total = slices.fold<double>(0, (sum, slice) => sum + slice.value);

    return Row(
      children: [
        Expanded(
          child: PieChart(
            PieChartData(
              sectionsSpace: 2,
              centerSpaceRadius: 36,
              sections: [
                for (final slice in slices)
                  PieChartSectionData(
                    value: slice.value,
                    color: slice.color,
                    radius: 60,
                    title: total == 0
                        ? ''
                        : '${(slice.value / total * 100).round()}%',
                    titleStyle: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 16),
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final slice in slices)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(width: 12, height: 12, color: slice.color),
                    const SizedBox(width: 6),
                    Text(
                      '${slice.label} (${slice.value.toInt()})',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class LineChartCard extends StatelessWidget {
  const LineChartCard({super.key, required this.spots});

  final List<FlSpot> spots;

  @override
  Widget build(BuildContext context) {
    if (spots.isEmpty) return const EmptyChartMessage();
    final maxValue = spots.map((spot) => spot.y).fold<double>(0, math.max);

    return Padding(
      padding: const EdgeInsets.only(top: 8, right: 8),
      child: LineChart(
        LineChartData(
          minY: 0,
          maxY: maxValue <= 0 ? 1 : maxValue * 1.2,
          gridData: const FlGridData(show: true, drawVerticalLine: false),
          borderData: FlBorderData(show: false),
          titlesData: const FlTitlesData(
            topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              axisNameWidget: Text('Timeframe →'),
              sideTitles: SideTitles(showTitles: false),
            ),
            leftTitles: AxisTitles(
              axisNameWidget: Text('Active events'),
              sideTitles: SideTitles(showTitles: true, reservedSize: 32),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              barWidth: 3,
              color: chartPalette.first,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                color: chartPalette.first.withValues(alpha: 0.12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class StatItem {
  const StatItem(this.label, this.value);

  final String label;
  final String value;
}

class StatGridCard extends StatelessWidget {
  const StatGridCard({super.key, required this.stats});

  final List<StatItem> stats;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        for (final stat in stats)
          Container(
            width: 130,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF6F7F9),
              border: Border.all(color: const Color(0xFFDDDDDD)),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  stat.label,
                  style: const TextStyle(fontSize: 12, color: Color(0xFF666666)),
                ),
                const SizedBox(height: 6),
                Text(
                  stat.value,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class TableCard extends StatelessWidget {
  const TableCard({super.key, required this.headers, required this.rows});

  final List<String> headers;
  final List<List<String>> rows;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) return const EmptyChartMessage();
    return SingleChildScrollView(
      child: Table(
        border: TableBorder.all(color: const Color(0xFFDDDDDD)),
        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
        children: [
          TableRow(
            decoration: const BoxDecoration(color: Color(0xFFF0F2F4)),
            children: [
              for (final header in headers)
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Text(
                    header,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
            ],
          ),
          for (final row in rows)
            TableRow(
              children: [
                for (final cell in row)
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text(cell),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class EmptyChartMessage extends StatelessWidget {
  const EmptyChartMessage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Text(
        'No events in this timeframe.',
        style: TextStyle(color: Color(0xFF888888)),
      ),
    );
  }
}
