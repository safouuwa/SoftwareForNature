import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/group_controller.dart';
import '../models/group.dart';
import '../models/user.dart';

const _kSheetWidth = 320.0;

// Number of colour choices shown in the picker at once.
const _kSwatchCount = 6;

/// Generates an effectively unlimited stream of visually distinct colours.
/// Hue is stepped by the golden angle so successive colours stay far apart;
/// fixed saturation/value keep every colour vivid and never white.
Color _paletteColor(int index) {
  final hue = (index * 137.508) % 360.0;
  return HSVColor.fromAHSV(1, hue, 0.65, 0.85).toColor();
}

/// Groups may not use white, black, or red. The palette never yields white or
/// black (fixed saturation/value), so in practice this rejects red hues.
bool _isAllowedColor(Color c) {
  final hsv = HSVColor.fromColor(c);
  final isBlack = hsv.value < 0.15;
  final isWhite = hsv.saturation < 0.12 && hsv.value > 0.9;
  final isRed = (hsv.hue < 20 || hsv.hue > 340) && hsv.saturation > 0.35;
  return !(isBlack || isWhite || isRed);
}

/// First allowed palette colour whose ARGB value isn't already [used].
Color _firstAvailableColor(Set<int> used) {
  for (var i = 0; i < 1000; i++) {
    final c = _paletteColor(i);
    if (_isAllowedColor(c) && !used.contains(c.toARGB32())) return c;
  }
  return _paletteColor(0);
}

/// The currently [selected] colour followed by unused, allowed palette colours,
/// so a colour claimed by another group (or a banned one) is never offered.
List<Color> _availableSwatches(Set<int> used, Color selected) {
  final result = <Color>[selected];
  final selectedValue = selected.toARGB32();
  for (var i = 0; i < 1000 && result.length < _kSwatchCount; i++) {
    final c = _paletteColor(i);
    final value = c.toARGB32();
    if (value == selectedValue || used.contains(value)) continue;
    if (!_isAllowedColor(c)) continue;
    result.add(c);
  }
  return result;
}

void showGroupSideSheet(BuildContext context) {
  showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close',
    barrierColor: Colors.black26,
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (_, __, ___) => const _GroupSideSheet(),
    transitionBuilder: (_, anim, __, child) => SlideTransition(
      position: Tween(begin: const Offset(1, 0), end: Offset.zero).animate(
        CurvedAnimation(parent: anim, curve: Curves.easeOut),
      ),
      child: child,
    ),
  );
}

// ── Sheet root ─────────────────────────────────────────────────────────────

class _GroupSideSheet extends StatefulWidget {
  const _GroupSideSheet();

  @override
  State<_GroupSideSheet> createState() => _GroupSideSheetState();
}

enum _SheetMode { list, create, edit }

class _GroupSideSheetState extends State<_GroupSideSheet> {
  _SheetMode _mode = _SheetMode.list;
  Group? _editingGroup;

  final _nameController = TextEditingController();
  String? _nameError;
  Color _selectedColor = _paletteColor(0);
  final Set<int> _selectedUserIds = {};

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _openCreate() {
    _nameController.clear();
    final used = context.read<GroupController>().usedColorValues();
    _selectedColor = _firstAvailableColor(used);
    setState(() {
      _selectedUserIds.clear();
      _editingGroup = null;
      _nameError = null;
      _mode = _SheetMode.create;
    });
  }

  Future<void> _openEdit(Group group) async {
    _nameController.text = group.name;
    _selectedColor = group.color;
    final members = await context.read<GroupController>().memberIds(group.id);
    if (!mounted) return;
    setState(() {
      _selectedUserIds
        ..clear()
        ..addAll(members);
      _editingGroup = group;
      _nameError = null;
      _mode = _SheetMode.edit;
    });
  }

  void _backToList() => setState(() => _mode = _SheetMode.list);

  void _toggleUser(int userId) {
    setState(() {
      if (!_selectedUserIds.remove(userId)) _selectedUserIds.add(userId);
    });
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    final ctrl = context.read<GroupController>();
    if (name.isEmpty) {
      setState(() => _nameError = 'Name is required.');
      return;
    }
    if (ctrl.isNameTaken(name, excludeId: _editingGroup?.id)) {
      setState(() => _nameError = 'That name is already in use.');
      return;
    }
    final members = _selectedUserIds.toList();
    if (_mode == _SheetMode.create) {
      await ctrl.createGroup(
        name: name,
        color: _selectedColor,
        memberIds: members,
      );
    } else if (_mode == _SheetMode.edit && _editingGroup != null) {
      await ctrl.updateGroup(
        _editingGroup!.copyWith(name: name, color: _selectedColor),
        memberIds: members,
      );
    }
    _backToList();
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: Material(
        color: Colors.white,
        elevation: 8,
        child: SizedBox(
          width: _kSheetWidth,
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _SheetHeader(
                  mode: _mode,
                  onBack: _backToList,
                  onClose: () => Navigator.of(context).pop(),
                ),
                const Divider(height: 1),
                Expanded(
                  child: _mode == _SheetMode.list
                      ? _GroupList(
                          onEdit: _openEdit,
                          onNew: _openCreate,
                        )
                      : _GroupForm(
                          nameController: _nameController,
                          nameError: _nameError,
                          onNameChanged: () {
                            if (_nameError != null) {
                              setState(() => _nameError = null);
                            }
                          },
                          editingGroupId: _editingGroup?.id,
                          selectedColor: _selectedColor,
                          onColorChanged: (c) =>
                              setState(() => _selectedColor = c),
                          selectedUserIds: _selectedUserIds,
                          onToggleUser: _toggleUser,
                          onSave: _save,
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Header ─────────────────────────────────────────────────────────────────

class _SheetHeader extends StatelessWidget {
  const _SheetHeader({
    required this.mode,
    required this.onBack,
    required this.onClose,
  });

  final _SheetMode mode;
  final VoidCallback onBack;
  final VoidCallback onClose;

  String get _title => switch (mode) {
        _SheetMode.list   => 'Manage Groups',
        _SheetMode.create => 'New Group',
        _SheetMode.edit   => 'Edit Group',
      };

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          if (mode != _SheetMode.list)
            GestureDetector(
              onTap: onBack,
              child: const Icon(Icons.arrow_back, size: 20, color: Color(0xFF475569)),
            )
          else
            const Icon(Icons.group_outlined, size: 20, color: Color(0xFF8B5CF6)),
          const SizedBox(width: 10),
          Text(
            _title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1E293B),
            ),
          ),
          const Spacer(),
          GestureDetector(
            onTap: onClose,
            child: const Icon(Icons.close, size: 20, color: Color(0xFF94A3B8)),
          ),
        ],
      ),
    );
  }
}

// ── List view ──────────────────────────────────────────────────────────────

class _GroupList extends StatelessWidget {
  const _GroupList({
    required this.onEdit,
    required this.onNew,
  });

  final void Function(Group) onEdit;
  final VoidCallback onNew;

  @override
  Widget build(BuildContext context) {
    return Consumer<GroupController>(
      builder: (_, ctrl, __) {
        if (ctrl.loading) {
          return const Center(child: CircularProgressIndicator());
        }
        final groups = ctrl.groups;
        return Column(
          children: [
            Expanded(
              child: groups.isEmpty
                  ? const Center(
                      child: Text(
                        'No groups yet.',
                        style: TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      itemCount: groups.length,
                      separatorBuilder: (_, __) => const Divider(
                        height: 1,
                        indent: 16,
                        endIndent: 16,
                      ),
                      itemBuilder: (_, i) => _GroupTile(
                        group: groups[i],
                        onEdit: () => onEdit(groups[i]),
                      ),
                    ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: onNew,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('New Group'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF8B5CF6),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    elevation: 0,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _GroupTile extends StatelessWidget {
  const _GroupTile({
    required this.group,
    required this.onEdit,
  });

  final Group group;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              color: group.color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              group.name,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Color(0xFF334155),
              ),
            ),
          ),
          IconButton(
            onPressed: onEdit,
            icon: const Icon(Icons.edit_outlined, size: 18),
            color: const Color(0xFF64748B),
            padding: const EdgeInsets.all(4),
            constraints: const BoxConstraints(),
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}

// ── Create / Edit form ─────────────────────────────────────────────────────

class _GroupForm extends StatelessWidget {
  const _GroupForm({
    required this.nameController,
    required this.nameError,
    required this.onNameChanged,
    required this.editingGroupId,
    required this.selectedColor,
    required this.onColorChanged,
    required this.selectedUserIds,
    required this.onToggleUser,
    required this.onSave,
  });

  final TextEditingController nameController;
  final String? nameError;
  final VoidCallback onNameChanged;
  final int? editingGroupId;
  final Color selectedColor;
  final void Function(Color) onColorChanged;
  final Set<int> selectedUserIds;
  final void Function(int) onToggleUser;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<GroupController>();
    final used = ctrl.usedColorValues(excludeId: editingGroupId);
    final swatches = _availableSwatches(used, selectedColor);
    final selectedUsers =
        ctrl.users.where((u) => selectedUserIds.contains(u.id)).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _FieldLabel('Name'),
                const SizedBox(height: 8),
                TextField(
                  controller: nameController,
                  autofocus: true,
                  maxLength: 15,
                  textCapitalization: TextCapitalization.words,
                  onChanged: (_) => onNameChanged(),
                  decoration: InputDecoration(
                    hintText: 'Group name',
                    hintStyle: const TextStyle(color: Color(0xFFCBD5E1)),
                    errorText: nameError,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    border: _border(const Color(0xFFE2E8F0)),
                    enabledBorder: _border(const Color(0xFFE2E8F0)),
                    focusedBorder: _border(const Color(0xFF8B5CF6), width: 1.5),
                  ),
                ),
                const SizedBox(height: 24),
                const _FieldLabel('Color'),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: swatches.map((color) {
                    final selected = color.toARGB32() == selectedColor.toARGB32();
                    return GestureDetector(
                      onTap: () => onColorChanged(color),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: selected
                              ? Border.all(color: Colors.white, width: 2)
                              : null,
                          boxShadow: selected
                              ? [
                                  BoxShadow(
                                    color: color.withValues(alpha: 0.5),
                                    blurRadius: 6,
                                    spreadRadius: 1,
                                  ),
                                ]
                              : null,
                        ),
                        child: selected
                            ? const Icon(Icons.check,
                                color: Colors.white, size: 16)
                            : null,
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 24),
                _FieldLabel('Members (${selectedUserIds.length})'),
                const SizedBox(height: 8),
                _UserSearchField(
                  selectedUserIds: selectedUserIds,
                  onAdd: onToggleUser,
                ),
                if (selectedUsers.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: selectedUsers
                        .map((u) => Chip(
                              label: Text(u.name),
                              labelStyle: const TextStyle(
                                fontSize: 13,
                                color: Color(0xFF334155),
                              ),
                              backgroundColor: const Color(0xFFF1F5F9),
                              side: BorderSide.none,
                              onDeleted: () => onToggleUser(u.id),
                              deleteIconColor: const Color(0xFF94A3B8),
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                              visualDensity: VisualDensity.compact,
                            ))
                        .toList(),
                  ),
                ],
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.all(20),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: onSave,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF8B5CF6),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                elevation: 0,
              ),
              child: const Text(
                'Save',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ),
      ],
    );
  }

  OutlineInputBorder _border(Color color, {double width = 1}) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: color, width: width),
      );
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: Color(0xFF475569),
      ),
    );
  }
}

// ── Searchable user dropdown ─────────────────────────────────────────────────

class _UserSearchField extends StatefulWidget {
  const _UserSearchField({
    required this.selectedUserIds,
    required this.onAdd,
  });

  final Set<int> selectedUserIds;
  final void Function(int) onAdd;

  @override
  State<_UserSearchField> createState() => _UserSearchFieldState();
}

class _UserSearchFieldState extends State<_UserSearchField> {
  TextEditingController? _fieldController;

  @override
  Widget build(BuildContext context) {
    final users = context.watch<GroupController>().users;
    final available =
        users.where((u) => !widget.selectedUserIds.contains(u.id)).toList();

    return Autocomplete<User>(
      // Autocomplete only re-runs optionsBuilder when the field text changes,
      // so without this key the dropdown's list would go stale after a member
      // is added or removed. Re-keying on the current selection forces a
      // refresh so just-removed users reappear and added ones drop out.
      key: ValueKey(Object.hashAll(widget.selectedUserIds)),
      optionsBuilder: (value) {
        final query = value.text.trim().toLowerCase();
        return available.where(
          (u) => query.isEmpty || u.name.toLowerCase().contains(query),
        );
      },
      displayStringForOption: (u) => u.name,
      onSelected: (u) {
        widget.onAdd(u.id);
        _fieldController?.clear();
        FocusManager.instance.primaryFocus?.unfocus();
      },
      fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
        _fieldController = controller;
        return TextField(
          controller: controller,
          focusNode: focusNode,
          decoration: InputDecoration(
            hintText: available.isEmpty
                ? 'All users added'
                : 'Search users…',
            hintStyle: const TextStyle(color: Color(0xFFCBD5E1)),
            prefixIcon: const Icon(Icons.search,
                size: 18, color: Color(0xFF94A3B8)),
            enabled: available.isNotEmpty,
            isDense: true,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            border: _border(const Color(0xFFE2E8F0)),
            enabledBorder: _border(const Color(0xFFE2E8F0)),
            focusedBorder: _border(const Color(0xFF8B5CF6), width: 1.5),
          ),
        );
      },
      optionsViewBuilder: (context, onSelected, options) {
        return Align(
          alignment: Alignment.topLeft,
          child: Material(
            elevation: 4,
            borderRadius: BorderRadius.circular(8),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxHeight: 200,
                maxWidth: _kSheetWidth - 40,
              ),
              child: ListView.builder(
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                itemCount: options.length,
                itemBuilder: (context, i) {
                  final user = options.elementAt(i);
                  return InkWell(
                    onTap: () => onSelected(user),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      child: Text(
                        user.name,
                        style: const TextStyle(
                          fontSize: 14,
                          color: Color(0xFF334155),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }

  OutlineInputBorder _border(Color color, {double width = 1}) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: color, width: width),
      );
}
