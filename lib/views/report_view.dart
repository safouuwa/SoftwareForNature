import 'package:flutter/material.dart';
import 'package:softwarefornature/controllers/controllers.dart';
import 'package:softwarefornature/widgets/widgets.dart';

// main report view
class ReportSection {
  const ReportSection({
    required this.id,
    required this.title,
    required this.builder,
  });

  final String id;
  final String title;

  final WidgetBuilder builder;
}

class ReportView extends StatefulWidget {
  const ReportView({
    super.key,
    required this.controller,
    this.initialSelectedIds,
    this.sections,
    this.onReturn,
  });

  final MainController controller;
  final Set<String>? initialSelectedIds;

  final List<ReportSection>? sections;

  final VoidCallback? onReturn;

  @override
  State<ReportView> createState() => _ReportViewState();
}

class _ReportViewState extends State<ReportView> {
  static const List<String> _exportFormats = ['.PDF', '.DOCS'];
  String _selectedFormat = '.PDF';

  int _pageIndex = 0;

  List<ReportSection> get _sections =>
      widget.sections ?? _placeholderSections();

  /// Total pages = title page + one page per section.
  int get _pageCount => _sections.length + 1;

  String get _reportTitle {
    final range = widget.controller.currentTimeView;
    return "${_formatDate(range.start)} - ${_formatDate(range.end)}";
  }

  late Set<String> _selectedIds;
  @override
  void initState() {
    super.initState();
    _selectedIds = widget.initialSelectedIds ?? baseReportCriterionIds;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFFFFF),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 900;
            if (isWide) {
              return _buildWideLayout();
            }
            return _buildNarrowLayout();
          },
        ),
      ),
    );
  }

  // -------------------------------------------------------------------------
  // Layouts
  // -------------------------------------------------------------------------

  Widget _buildWideLayout() {
    return Column(
      children: [
        _buildTopBar(),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: 320,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _buildEventsPanel(),
                      const Spacer(),
                      _buildExportPanel(),
                    ],
                  ),
                ),
              ),
              Expanded(child: _buildDocumentArea()),
              SizedBox(width: 300, child: _buildTableOfContents()),
            ],
          ),
        ),
        _buildPageFooter(),
      ],
    );
  }

  Widget _buildNarrowLayout() {
    return Column(
      children: [
        _buildTopBar(),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildEventsPanel(),
              const SizedBox(height: 16),
              _buildTableOfContents(),
              const SizedBox(height: 16),
              SizedBox(height: 480, child: _buildDocumentArea()),
              const SizedBox(height: 16),
              _buildExportPanel(),
            ],
          ),
        ),
        _buildPageFooter(),
      ],
    );
  }

  // -------------------------------------------------------------------------
  // Top bar (Return button + vertical scroll affordance)
  // -------------------------------------------------------------------------

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Material(
            color: Colors.blue,
            borderRadius: BorderRadius.circular(4),
            child: InkWell(
              borderRadius: BorderRadius.circular(4),
              onTap: widget.onReturn ?? () => Navigator.of(context).maybePop(),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.arrow_back, color: Colors.white),
                    SizedBox(width: 12),
                    Text(
                      'Return',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------------------
  // Table of contents (left panel)
  // -------------------------------------------------------------------------

  Widget _buildTableOfContents() {
    return Container(
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(border: Border.all(color: Colors.black)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Report content:',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              Spacer(),
              IconButton(icon: Icon(Icons.edit), onPressed: () => _editReportContent(),)
            ],
          ),
          const SizedBox(height: 20),
          Expanded(
            child: ListView.separated(
              itemCount: _sections.length,
              separatorBuilder: (_, __) => const SizedBox(height: 16),
              itemBuilder: (context, index) {
                final section = _sections[index];
                final isCurrent = _pageIndex == index + 1;
                return Text(
                  '${index + 1}) ${section.title.toUpperCase()}',
                  style: TextStyle(
                    fontSize: 16,
                    height: 1.3,
                    fontWeight: isCurrent
                        ? FontWeight.bold
                        : FontWeight.normal,
                    color: isCurrent ? Colors.blue : Colors.black,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _editReportContent() async {
    final chosenIds = await ReportTemplateSheet.show(
      context,
      selectedIds: _selectedIds,
    );
    if (chosenIds == null) return;
    setState(() {
      _selectedIds = chosenIds;
      // Keep the current page within range if the report got shorter.
      if (_pageIndex >= _pageCount) {
        _pageIndex = (_pageCount - 1).clamp(0, _pageCount - 1);
      }
    });
  }

  // -------------------------------------------------------------------------
  // Document area (center) — read-only preview, paginated
  // -------------------------------------------------------------------------

  Widget _buildDocumentArea() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 560),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: Colors.black),
            boxShadow: const [
              BoxShadow(
                color: Color(0x22000000),
                blurRadius: 12,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: _buildPage(_pageIndex),
          ),
        ),
      ),
    );
  }

  Widget _buildPage(int index) {
    // Page 0 is the cover/title page.
    if (index == 0) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Report\n$_reportTitle',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.bold,
              height: 1.2,
            ),
          ),
        ],
      );
    }

    final section = _sections[index - 1];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$index) ${section.title}',
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 20),
        Expanded(child: section.builder(context)),
      ],
    );
  }

  // -------------------------------------------------------------------------
  // Events panel (top-right)
  // -------------------------------------------------------------------------

  Widget _buildEventsPanel() {
    final count = widget.controller.currentEventsInView().length;
    final range = widget.controller.currentTimeView;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(border: Border.all(color: Colors.black)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Events:',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Text(
            'All Events from timeframe\n'
            '(${_formatDate(range.start)} - ${_formatDate(range.end)})\n'
            '$count event${count == 1 ? '' : 's'}',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: Material(
              color: Colors.orange,
              borderRadius: BorderRadius.circular(4),
              child: InkWell(
                borderRadius: BorderRadius.circular(4),
                onTap:
                    widget.onReturn ?? () => Navigator.of(context).maybePop(),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Text(
                    'Return to change\ntimeframe',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white, fontSize: 13),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------------------
  // Export panel (bottom-right)
  // -------------------------------------------------------------------------

  Widget _buildExportPanel() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(border: Border.all(color: Colors.black)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Export Report',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final format in _exportFormats) ...[
                _buildFormatButton(format),
                if (format != _exportFormats.last) const SizedBox(width: 8),
              ],
            ],
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: Material(
              color: Colors.green,
              borderRadius: BorderRadius.circular(4),
              child: InkWell(
                borderRadius: BorderRadius.circular(4),
                onTap: _onDownload,
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  child: Text(
                    'Download',
                    style: TextStyle(color: Colors.white, fontSize: 15),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFormatButton(String format) {
    final selected = _selectedFormat == format;
    return Expanded(
      child: Material(
        color: selected ? Colors.blue : Colors.white,
        borderRadius: BorderRadius.circular(4),
        child: InkWell(
          borderRadius: BorderRadius.circular(4),
          onTap: () => setState(() => _selectedFormat = format),
          child: Container(
            decoration: BoxDecoration(
              border: Border.all(color: Colors.black),
              borderRadius: BorderRadius.circular(4),
            ),
            padding: const EdgeInsets.symmetric(vertical: 10),
            alignment: Alignment.center,
            child: Text(
              format,
              style: TextStyle(
                color: selected ? Colors.white : Colors.black,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _onDownload() {
    // Export wiring coming
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Export as $_selectedFormat coming soon')),
    );
  }

  //footer=

  Widget _buildPageFooter() {
    return Container(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Colors.black)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            icon: const Icon(Icons.keyboard_arrow_left),
            tooltip: 'Previous page',
            onPressed: _pageIndex > 0
                ? () => setState(() => _pageIndex--)
                : null,
          ),
          Text('Page ${_pageIndex + 1}/$_pageCount'),
          IconButton(
            icon: const Icon(Icons.keyboard_arrow_right),
            tooltip: 'Next page',
            onPressed: _pageIndex < _pageCount - 1
                ? () => setState(() => _pageIndex++)
                : null,
          ),
        ],
      ),
    );
  }

  // helper method

  static String _formatDate(DateTime d) {
    final dd = d.day.toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    return '$dd-$mm-${d.year}';
  }

  List<ReportSection> _placeholderSections() {
    //later retrieved from controller
    const titles = [
      'Frequency of events per location',
      'Frequency of events per category',
      'Activity over time',
      'Average duration per category',
      'Events per group',
    ];
    return [
      for (var i = 0; i < titles.length; i++)
        ReportSection(
          id: 'placeholder_$i',
          title: titles[i],
          builder: (context) => Center(
            child: Container(
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFFF2F2F2),
                border: Border.all(color: const Color(0xFFCCCCCC)),
              ),
              child: Text(
                '${titles[i]}\n(visualization placeholder)',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFF666666)),
              ),
            ),
          ),
        ),
    ];
  }
}
