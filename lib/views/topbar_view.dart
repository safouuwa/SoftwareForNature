import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:softwarefornature/controllers/controllers.dart';

import '../widgets/widgets.dart';

class TopBarView extends StatelessWidget {
  const TopBarView({super.key, required this.mainController});

  final MainController mainController;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 12, right: 12, top: 12),
          child: Row(
            children: [
              TimeRangeSelector(
                initialAnchor: mainController.currentTimeView.start,
                initialPreset: guessPreset(mainController.currentTimeView),
                onChange: (anchor, preset, end) =>
                    applyPreset(mainController, anchor, preset, end),
              ),
              const SizedBox(width: 8),
              _FilterEventsButton(),
              const SizedBox(width: 8),
              const Expanded(child: _SearchField()),
              const SizedBox(width: 8),
              _ManageGroupsButton(),
              const SizedBox(width: 8),
              _ManageEventsButton(),
            ],
          ),
        ),
        SizedBox(height: 8),
        Divider(),
      ],
    );
  }
}

class _FilterEventsButton extends StatelessWidget {
  const _FilterEventsButton();

  @override
  Widget build(BuildContext context) {
    final active = context.watch<MainController>().hasActiveFilters;
    return _ToolbarButton(
      icon: Icons.tune,
      label: 'Filters',
      active: active,
      onTap: () => showFilterDialog(context),
    );
  }
}

/// Free-text search box that filters events by title/description as you type.
class _SearchField extends StatefulWidget {
  const _SearchField();

  @override
  State<_SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<_SearchField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: context.read<MainController>().searchQuery,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.read<MainController>();
    final hasText = _controller.text.isNotEmpty;
    return SizedBox(
      height: 38,
      child: TextField(
        controller: _controller,
        onChanged: (value) {
          controller.setSearchQuery(value);
          setState(() {}); // toggle the clear button
        },
        textAlignVertical: TextAlignVertical.center,
        style: const TextStyle(fontSize: 14, color: Color(0xFF334155)),
        decoration: InputDecoration(
          isDense: true,
          hintText: 'Search events…',
          hintStyle: const TextStyle(fontSize: 14, color: Color(0xFF94A3B8)),
          prefixIcon: const Icon(Icons.search, size: 18, color: Color(0xFF8B5CF6)),
          prefixIconConstraints:
              const BoxConstraints(minWidth: 36, minHeight: 36),
          suffixIcon: hasText
              ? IconButton(
                  icon: const Icon(Icons.close, size: 16),
                  color: const Color(0xFF94A3B8),
                  splashRadius: 16,
                  onPressed: () {
                    _controller.clear();
                    controller.setSearchQuery('');
                    setState(() {});
                  },
                )
              : null,
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(vertical: 8),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide: const BorderSide(color: Color(0xFF8B5CF6), width: 1.5),
          ),
        ),
      ),
    );
  }
}

class _ManageGroupsButton extends StatelessWidget {
  const _ManageGroupsButton();

  @override
  Widget build(BuildContext context) {
    return _ToolbarButton(
      icon: Icons.group_outlined,
      label: 'Groups',
      onTap: () => showGroupSideSheet(context),
    );
  }
}

class _ManageEventsButton extends StatelessWidget {
  const _ManageEventsButton();

  @override
  Widget build(BuildContext context) {
    return _ToolbarButton(
      icon: Icons.add_location_alt_outlined,
      label: 'Create Event',
      onTap: () => showEventSideSheet(context),
    );
  }
}

class _ToolbarButton extends StatelessWidget {
  const _ToolbarButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  /// Highlights the button (used by the filter button when filters are on).
  final bool active;

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFF8B5CF6);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: active ? const Color(0xFFF3EEFE) : Colors.white,
          border: Border.all(
            color: active ? accent : const Color(0xFFCBD5E1),
          ),
          borderRadius: BorderRadius.circular(6),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 4,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: accent),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: active ? accent : const Color(0xFF475569),
              ),
            ),
          ],
        ),
      ),
    );
  }
}