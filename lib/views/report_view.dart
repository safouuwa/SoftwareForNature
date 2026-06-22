import 'dart:typed_data';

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
    required this.reportController,
    this.initialSelectedIds,
    this.sections,
    this.onReturn,
  });

  final MainController controller;
  final ReportController reportController;
  final Set<String>? initialSelectedIds;

  final List<ReportSection>? sections;

  final VoidCallback? onReturn;

  @override
  State<ReportView> createState() => _ReportViewState();
}

class _ReportViewState extends State<ReportView> {
  static const List<String> _exportFormats = ['.PDF', '.DOCS'];

  List<ReportSection> get _sections =>
      widget.sections ??
      widget.reportController.generateReport(
        widget.controller,
        includedIds: widget.reportController.selectedIds,
      );

  /// Total pages = title page + one page per section.
  int get _pageCount => _sections.length + 1;

  int get _pageIndex => widget.reportController.pageIndex;

  String get _reportTitle {
    final range = widget.controller.baseTimeView;
    return "${_formatDate(range.start)} - ${_formatDate(range.end)}";
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.reportController,
      builder: (context, _) => Scaffold(
        backgroundColor: const Color(0xFFFFFFFF),
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 900;
              if (isWide) {
                return _buildWideLayout();
              }
              return _buildMobileLayout();
            },
          ),
        ),
      ),
    );
  }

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

  Widget _buildMobileLayout() {
    return Column(
      children: [
        _buildMobileTopBar(),
        Expanded(child: _buildDocumentArea()),
        _buildPageFooter(),
      ],
    );
  }

  /// top bar
  Widget _buildMobileTopBar() {
    return Container(
      color: const Color(0xFFBDBDBD),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          // Back
          MobileToolbarButton(
            icon: Icons.arrow_back,
            color: Colors.white,
            iconColor: Colors.black,
            onTap: widget.onReturn ?? () => Navigator.of(context).maybePop(),
            tooltip: 'Return',
          ),
          const Spacer(),
          // Download
          MobileToolbarButton(
            icon: Icons.download,
            color: const Color(0xFF4CAF50),
            iconColor: Colors.white,
            onTap: () => _showMobileExportSheet(context),
            tooltip: 'Export',
          ),
          const SizedBox(width: 8),
          // report content
          MobileToolbarButton(
            icon: Icons.calendar_today,
            color: const Color(0xFF8B4513),
            iconColor: Colors.white,
            onTap: () => _showMobileInfoSheet(context),
            tooltip: 'Events info',
          ),
          const SizedBox(width: 8),
          // Info
          MobileToolbarButton(
            icon: Icons.info_outline,
            color: Colors.black,
            iconColor: Colors.white,
            onTap: () =>_showMobileContentsSheet(context),
            tooltip: 'Report content',
            shape: const CircleBorder(),
          ),
        ],
      ),
    );
  }

  //Export Report
  void _showMobileExportSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return ListenableBuilder(
          listenable: widget.reportController,
          builder: (context, _) => Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      'Export Report',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    MobileCloseButton(onTap: () => Navigator.of(ctx).pop()),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    for (final format in _exportFormats) ...[
                      _buildFormatButton(format),
                      if (format != _exportFormats.last)
                        const SizedBox(width: 8),
                    ],
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: Material(
                    color: Colors.green,
                    borderRadius: BorderRadius.circular(8),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () {
                        Navigator.of(ctx).pop();
                        _onDownload();
                      },
                      child: const Padding(
                        padding: EdgeInsets.symmetric(vertical: 14),
                        child: Text(
                          'Download',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  //Report content
  void _showMobileContentsSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return ListenableBuilder(
          listenable: widget.reportController,
          builder: (context, _) {
            final sections = _sections;
            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.55,
              minChildSize: 0.35,
              maxChildSize: 0.85,
              builder: (context, scrollController) {
                return Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text(
                            'Report content:',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Spacer(),
                          MobileCloseButton(
                            onTap: () => Navigator.of(ctx).pop(),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Expanded(
                        child: ListView.separated(
                          controller: scrollController,
                          itemCount: sections.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 14),
                          itemBuilder: (context, index) {
                            final section = sections[index];
                            final isCurrent = _pageIndex == index + 1;
                            return Text(
                              '${index + 1}) ${section.title.toUpperCase()}',
                              style: TextStyle(
                                fontSize: 16,
                                height: 1.4,
                                fontWeight: isCurrent
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                color: isCurrent ? Colors.blue : Colors.black,
                              ),
                            );
                          },
                        ),
                      ),
                      Align(
                        alignment: Alignment.bottomRight,
                        child: IconButton(
                          icon: const Icon(Icons.edit),
                          tooltip: 'Edit template',
                          onPressed: () {
                            Navigator.of(ctx).pop();
                            _editReportContent(mobile: true);
                          },
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  /// Bottom sheet Events info 
  void _showMobileInfoSheet(BuildContext context) {
    final count = widget.controller.currentEventsInView().length;
    final range = widget.controller.baseTimeView;

    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text(
                  'Events',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                MobileCloseButton(onTap: () => Navigator.of(ctx).pop()),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'All events from timeframe\n'
              '(${_formatDate(range.start)} – ${_formatDate(range.end)})\n'
              '$count event${count == 1 ? '' : 's'}',
              style: const TextStyle(fontSize: 15, height: 1.5),
            ),
            const SizedBox(height: 20),
            Align(
              alignment: Alignment.centerRight,
              child: Material(
                color: Colors.orange,
                borderRadius: BorderRadius.circular(8),
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    (widget.onReturn ?? () => Navigator.of(context).maybePop())
                        .call();
                  },
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    child: Text(
                      'Return to change timeframe',
                      style: TextStyle(color: Colors.white, fontSize: 14),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // topbar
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

  // report content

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
              const Expanded(
                child: Text(
                  'Report content:',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.edit),
                onPressed: () => _editReportContent(),
              ),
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

  Future<void> _editReportContent({bool mobile = false}) async {
    final chosenIds = await ReportTemplateSheet.show(
      context,
      selectedIds: widget.reportController.selectedIds,
      allReportCriteria: widget.reportController.allReportCriteria,
      mobile: mobile,
    );
    if (chosenIds == null) return;
    widget.reportController.selectedIds = chosenIds;
    // Keep the current page within range if the report got shorter.
    final newPageCount = (widget.reportController.selectedIds.length + 1);
    if (_pageIndex >= newPageCount) {
      widget.reportController.setPageIndex(
        (newPageCount - 1).clamp(0, newPageCount - 1),
      );
    }
    widget.reportController.notify();
  }

  // document a4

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

  // event panel

  Widget _buildEventsPanel() {
    final count = widget.controller.currentEventsInView().length;
    final range = widget.controller.baseTimeView;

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

  // download panel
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
    final selected = widget.reportController.selectedFormat == format;
    return Expanded(
      child: Material(
        color: selected ? Colors.blue : Colors.white,
        borderRadius: BorderRadius.circular(4),
        child: InkWell(
          borderRadius: BorderRadius.circular(4),
          onTap: () => widget.reportController.setSelectedFormat(format),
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

  // pages built
  List<ExportPage> _buildExportPages() {
    final sections = _sections;
    final pages = <ExportPage>[
      ExportPage(
        width: 760,
        height: 320,
        child: Center(
          child: Text(
            'Report\n$_reportTitle',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.bold,
              height: 1.2,
            ),
          ),
        ),
      ),
    ];

    for (var i = 0; i < sections.length; i++) {
      final section = sections[i];
      pages.add(
        ExportPage(
          width: 760,
          height: 520,
          child: Builder(
            builder: (context) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${i + 1}) ${section.title}',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 20),
                Expanded(child: section.builder(context)),
              ],
            ),
          ),
        ),
      );
    }
    return pages;
  }

  Future<void> _onDownload() async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final range = widget.controller.baseTimeView;
    final fileName =
        'report_${_formatDate(range.start)}_${_formatDate(range.end)}';

    final isPdf = widget.reportController.selectedFormat == '.PDF';
    final ext = isPdf ? 'pdf' : 'docx';

    // Block interaction with a spinner while we render the pages off-screen
    // (rendering each chart takes a moment).
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    final Uint8List bytes;
    try {
      final pages = _buildExportPages();
      bytes = isPdf
          ? await ReportExporter.buildPdfBytes(pages)
          : await ReportExporter.buildDocxBytes(pages);
    } catch (error) {
      navigator.pop(); // dismiss the spinner
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text('Could not export report: $error')),
      );
      return;
    }

    // Dismiss the spinner before opening the Save As dialog so it can't get
    // stuck behind the native dialog when the user cancels.
    navigator.pop();

    try {
      final savedPath =
          await ReportExporter.save(fileName: fileName, bytes: bytes, ext: ext);
      if (!mounted) return;
      final cancelled = savedPath == null || savedPath.isEmpty;
      messenger.showSnackBar(
        SnackBar(
          content: Text(cancelled ? 'Export cancelled' : 'Saved $fileName.$ext'),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text('Could not export report: $error')),
      );
    }
  }

  //footer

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
                ? () => widget.reportController.setPageIndex(_pageIndex - 1)
                : null,
          ),
          Text('Page ${_pageIndex + 1}/$_pageCount'),
          IconButton(
            icon: const Icon(Icons.keyboard_arrow_right),
            tooltip: 'Next page',
            onPressed: _pageIndex < _pageCount - 1
                ? () => widget.reportController.setPageIndex(_pageIndex + 1)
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
}
