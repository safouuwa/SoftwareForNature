import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'report_charts.dart';

// template editor
class ReportTemplateSheet extends StatefulWidget {
  const ReportTemplateSheet({super.key, required this.selectedIds, required this.allReportCriteria});

  // should come from controller soon
  final Set<String> selectedIds;
  final List<ReportCriterion> allReportCriteria;

  static Future<Set<String>?> show(
    BuildContext context, {
    required Set<String> selectedIds,
    required List<ReportCriterion> allReportCriteria
  }) {
    return showGeneralDialog<Set<String>>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Edit report template',
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 250),
      pageBuilder: (context, animation, secondaryAnimation) {
        return Align(
          alignment: Alignment.centerRight,
          child: ReportTemplateSheet(selectedIds: selectedIds, allReportCriteria: allReportCriteria),
        );
      },
    );
  }

  @override
  State<ReportTemplateSheet> createState() => _ReportTemplateSheetState();
}

class _ReportTemplateSheetState extends State<ReportTemplateSheet> {
  static const Color muted = Color(0xFF999999);
  late List<String?> _slots;

  @override
  void initState() {
    super.initState();
    _slots = [
      for (final criterion in widget.allReportCriteria)
        if (widget.selectedIds.contains(criterion.id)) criterion.id,
    ];
    if (_slots.isEmpty) _slots = <String?>[null];
  }

  Set<String> get _chosenIds => _slots.whereType<String>().toSet();

  bool get _hasUnusedCriteria => _chosenIds.length < widget.allReportCriteria.length;

  List<ReportCriterion> _availableFor(int slotIndex) {
    final takenElsewhere = <String>{
      for (var i = 0; i < _slots.length; i++)
        if (i != slotIndex && _slots[i] != null) _slots[i]!,
    };
    return [
      for (final criterion in widget.allReportCriteria)
        if (!takenElsewhere.contains(criterion.id)) criterion,
    ];
  }

  void _addSlot() => setState(() => _slots.add(null));

  void _removeSlot(int index) => setState(() => _slots.removeAt(index));

  void _selectForSlot(int index, String? id) =>
      setState(() => _slots[index] = id);

  void _confirm() => Navigator.of(context).pop(_chosenIds);

  void _cancel() => Navigator.of(context).pop();

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final width = math.min(480.0, screenWidth * 0.85);

    return Material(
      color: Colors.white,
      elevation: 16,
      child: SizedBox(
        width: width,
        height: double.infinity,
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              const Divider(height: 1),
              Expanded(child: _buildBody()),
              _buildFooter(),
            ],
          ),
        ),
      ),
    );
  }

  // header
  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 16, 16),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'Edit Report template',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
          ),
          Material(
            color: Colors.black,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: _cancel,
              child: const Padding(
                padding: EdgeInsets.all(6),
                child: Icon(Icons.close, color: Colors.white, size: 20),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // form
  Widget _buildBody() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
      children: [
        for (var i = 0; i < _slots.length; i++) _buildSlot(i),
        const SizedBox(height: 8),
        if (_hasUnusedCriteria) _buildAddButton(),
      ],
    );
  }

  Widget _buildSlot(int index) {
    final selectedId = _slots[index];
    final available = _availableFor(index);

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Criteria ${index + 1}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              if (_slots.length > 1)
                IconButton(
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  icon: const Icon(Icons.close, size: 18, color: muted),
                  tooltip: 'Remove criteria',
                  onPressed: () => _removeSlot(index),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: Colors.green),
              borderRadius: BorderRadius.circular(6),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                isExpanded: true,
                value: selectedId,
                hint: const Text(
                  'Select criteria',
                  style: TextStyle(color: muted),
                ),
                icon: const Icon(Icons.keyboard_arrow_down),
                borderRadius: BorderRadius.circular(6),
                items: [
                  for (final criterion in available)
                    DropdownMenuItem<String>(
                      value: criterion.id,
                      child: Text(
                        criterion.title,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (id) => _selectForSlot(index, id),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddButton() {
    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(
        onPressed: _addSlot,
        style: TextButton.styleFrom(
          foregroundColor: Colors.black,
          padding: const EdgeInsets.symmetric(vertical: 8),
        ),
        icon: const Icon(Icons.add, size: 20),
        label: const Text(
          'Add new criteria',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  // footer
  Widget _buildFooter() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          ElevatedButton(
            onPressed: _cancel,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.black,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            ),
            child: const Text('Cancel'),
          ),
          const SizedBox(width: 12),
          ElevatedButton(
            onPressed: _chosenIds.isEmpty ? null : _confirm,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            ),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
  }
}
