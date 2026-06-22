import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../controllers/controllers.dart';
import '../models/group.dart';
import '../models/user.dart';
import '../utilities/app_colors.dart';
import 'side_sheet/side_sheet.dart';

const _kSheetWidth = 320.0;
const _kSwatchCount = 6;
Color _paletteColor(int index) {
  final hue = (index * 137.508) % 360.0;
  return HSVColor.fromAHSV(1, hue, 0.65, 0.85).toColor();
}

bool _isAllowedColor(Color c) {
  final hsv = HSVColor.fromColor(c);
  final isBlack = hsv.value < 0.15;
  final isWhite = hsv.saturation < 0.12 && hsv.value > 0.9;
  final isRed = (hsv.hue < 20 || hsv.hue > 340) && hsv.saturation > 0.35;
  return !(isBlack || isWhite || isRed);
}

Color _firstAvailableColor(Set<int> used) {
  for (var i = 0; i < 1000; i++) {
    final c = _paletteColor(i);
    if (_isAllowedColor(c) && !used.contains(c.toARGB32())) return c;
  }
  return _paletteColor(0);
}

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
  showSideSheet(context, const _GroupSideSheet());
}

class _GroupSideSheet extends StatefulWidget {
  const _GroupSideSheet();

  @override
  State<_GroupSideSheet> createState() => _GroupSideSheetState();
}

class _SheetMode {
  const _SheetMode._();

  static const String list = 'list';
  static const String create = 'create';
  static const String edit = 'edit';
}

class _GroupSideSheetState extends State<_GroupSideSheet> {
  String _mode = _SheetMode.list;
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
    final used = context.read<MainController>().usedColorValues();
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
    final members = await context.read<MainController>().memberIds(group.id);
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
    final ctrl = context.read<MainController>();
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
    return SideSheetScaffold(
      width: _kSheetWidth,
      header: SheetHeader(
        title: switch (_mode) {
          _SheetMode.create => 'New Group',
          _SheetMode.edit => 'Edit Group',
          _ => 'Manage Groups',
        },
        icon: _mode == _SheetMode.list ? Icons.group_outlined : null,
        onBack: _mode == _SheetMode.list ? null : _backToList,
        onClose: () => Navigator.of(context).pop(),
      ),
      child: _mode == _SheetMode.list
          ? _GroupList(onEdit: _openEdit, onNew: _openCreate)
          : _GroupForm(
              nameController: _nameController,
              nameError: _nameError,
              onNameChanged: () {
                if (_nameError != null) setState(() => _nameError = null);
              },
              editingGroupId: _editingGroup?.id,
              selectedColor: _selectedColor,
              onColorChanged: (c) => setState(() => _selectedColor = c),
              selectedUserIds: _selectedUserIds,
              onToggleUser: _toggleUser,
              onSave: _save,
            ),
    );
  }
}

class _GroupList extends StatelessWidget {
  const _GroupList({required this.onEdit, required this.onNew});

  final void Function(Group) onEdit;
  final VoidCallback onNew;

  @override
  Widget build(BuildContext context) {
    return Consumer<MainController>(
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
                        style:
                            TextStyle(color: AppColors.sheetMuted, fontSize: 14),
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
              child: SheetSubmitButton(
                label: 'New Group',
                icon: Icons.add,
                onPressed: onNew,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _GroupTile extends StatelessWidget {
  const _GroupTile({required this.group, required this.onEdit});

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
            decoration:
                BoxDecoration(color: group.color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              group.name,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.sheetText,
              ),
            ),
          ),
          IconButton(
            onPressed: onEdit,
            icon: const Icon(Icons.edit_outlined, size: 18),
            color: AppColors.sheetReadout,
            padding: const EdgeInsets.all(4),
            constraints: const BoxConstraints(),
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}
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
    final ctrl = context.watch<MainController>();
    final used = ctrl.usedColorValues(excludeId: editingGroupId);
    final swatches = _availableSwatches(used, selectedColor);
    final available =
        ctrl.users.where((u) => !selectedUserIds.contains(u.id)).toList();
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
                const SheetFieldLabel('Name'),
                const SizedBox(height: 8),
                TextField(
                  controller: nameController,
                  autofocus: true,
                  maxLength: 15,
                  textCapitalization: TextCapitalization.words,
                  onChanged: (_) => onNameChanged(),
                  decoration:
                      sheetInputDecoration('Group name', errorText: nameError),
                ),
                const SizedBox(height: 24),
                const SheetFieldLabel('Color'),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: swatches.map((color) {
                    final selected =
                        color.toARGB32() == selectedColor.toARGB32();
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
                SheetFieldLabel('Members (${selectedUserIds.length})'),
                const SizedBox(height: 8),
                SearchableDropdown<User>(
                  refreshKey: Object.hashAll(selectedUserIds),
                  hintText:
                      available.isEmpty ? 'All users added' : 'Search users…',
                  enabled: available.isNotEmpty,
                  maxWidth: _kSheetWidth - 40,
                  optionsBuilder: (query) {
                    final lower = query.toLowerCase();
                    return available.where(
                      (u) => lower.isEmpty || u.name.toLowerCase().contains(lower),
                    );
                  },
                  displayStringForOption: (u) => u.name,
                  onSelected: (u) => onToggleUser(u.id),
                  optionBuilder: (context, u) => Text(
                    u.name,
                    style:
                        const TextStyle(fontSize: 14, color: AppColors.sheetText),
                  ),
                ),
                if (selectedUsers.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final u in selectedUsers)
                        SheetChip(
                          label: u.name,
                          onDeleted: () => onToggleUser(u.id),
                        ),
                    ],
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
          child: SheetSubmitButton(label: 'Save', onPressed: onSave),
        ),
      ],
    );
  }
}
