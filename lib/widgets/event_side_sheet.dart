import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:board_datetime_picker/board_datetime_picker.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart' show getDatabasesPath;
import '../controllers/controllers.dart';
import '../models/models.dart';
import '../utilities/utilities.dart';
import 'event_location_field.dart';
import 'side_sheet/side_sheet.dart';

const _kSheetWidth = 380.0;
const _kMaxTitleLength = 30;

const _boardPickerOptions = BoardDateTimeOptions(
  activeColor: Color(0xFF8B5CF6),
  activeTextColor: Colors.white,
  useAmpm: false,
);

// TODO: replace with the signed-in user once auth exists.
const _kPlaceholderCreatorId = 1;

/// Opens the event side sheet; pass [event] to edit, omit to create.
void showEventSideSheet(BuildContext context, {Event? event}) {
  showSideSheet(context, _EventSideSheet(event: event));
}

String _fmtDateTime(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${d.year}-${two(d.month)}-${two(d.day)}  ${two(d.hour)}:${two(d.minute)}';
}

class _EventSideSheet extends StatelessWidget {
  const _EventSideSheet({this.event});

  final Event? event;

  @override
  Widget build(BuildContext context) {
    final isEditing = event != null;
    return SideSheetScaffold(
      width: _kSheetWidth,
      header: SheetHeader(
        title: isEditing ? 'Edit Event' : 'Create Event',
        icon: isEditing
            ? Icons.edit_location_alt_outlined
            : Icons.add_location_alt_outlined,
        onClose: () => Navigator.of(context).pop(),
      ),
      child: _EventForm(
        event: event,
        onDone: () => Navigator.of(context).pop(),
      ),
    );
  }
}

class _EventForm extends StatefulWidget {
  const _EventForm({required this.onDone, this.event});

  final VoidCallback onDone;
  final Event? event;

  @override
  State<_EventForm> createState() => _EventFormState();
}

class _EventFormState extends State<_EventForm> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

  int? _categoryId;
  int? _groupId;
  late DateTime _start;
  late DateTime _end;
  LatLng? _location;
  final Set<int> _selectedTagIds = {};
  final List<String> _newTagNames = [];
  String? _mediaPath;
  bool _submitted = false;
  bool _saving = false;

  bool get _isEditing => widget.event != null;

  late final MainController _controller;

  @override
  void initState() {
    super.initState();
    final ctrl = _controller = context.read<MainController>();
    final event = widget.event;
    if (event != null) {
      _titleController.text = event.title;
      _descriptionController.text = event.description;
      _categoryId = event.categoryId;
      _groupId = event.groupId;
      _start = event.startdate;
      _end = event.enddate;
      _location = LatLng(double.parse(event.lat), double.parse(event.lng));
      _mediaPath = event.mediapath.isEmpty ? null : event.mediapath;
      _loadTags(ctrl, event.id);
    } else {
      _syncDefaults(ctrl);
      // If data hasn't loaded yet, wait for it.
      if (ctrl.loading) ctrl.addListener(_onControllerChanged);
      _start = DateTime.now();
      _start = DateTime(
        _start.year,
        _start.month,
        _start.day,
        _start.hour,
        _start.minute,
      );
      _end = _start.add(const Duration(hours: 2));
    }
  }

  void _syncDefaults(MainController ctrl) {
    if (_categoryId == null && ctrl.categories.isNotEmpty) {
      _categoryId = ctrl.categories.first.id;
    }
    if (_groupId == null && ctrl.groups.isNotEmpty) {
      _groupId = ctrl.groups.first.id;
    }
  }

  void _onControllerChanged() {
    final ctrl = _controller;
    if (!ctrl.loading) {
      ctrl.removeListener(_onControllerChanged);
      if (!mounted) return;
      setState(() => _syncDefaults(ctrl));
    }
  }

  Future<void> _loadTags(MainController ctrl, int eventId) async {
    final ids = await ctrl.tagIdsForEvent(eventId);
    if (!mounted) return;
    setState(
      () => _selectedTagIds
        ..clear()
        ..addAll(ids),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_isEditing) return;
    final ctrl = context.read<MainController>();
    _categoryId ??= ctrl.categories.isNotEmpty ? ctrl.categories.first.id : null;
    _groupId ??= ctrl.groups.isNotEmpty ? ctrl.groups.first.id : null;
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime({required bool isStart}) async {
    final initial = isStart ? _start : _end;
    final picked = await showBoardDateTimePickerForDateTime(
      context: context,
      initialDate: initial,
      minimumDate: isStart ? DateTime(2000) : initial,
      maximumDate: isStart ? _end : DateTime(2100, 12, 31),
      options: _boardPickerOptions,
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isStart) {
        _start = picked;
        if (_end.isBefore(_start)) _end = _start.add(const Duration(hours: 1));
      } else {
        _end = picked;
      }
    });
  }

  Future<void> _pickMedia() async {
    final image = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (image == null) return;
    // image_picker stores in a temp cache the OS clears, so copy into a
    // persistent media folder next to the database.
    final mediaDir = Directory(p.join(await getDatabasesPath(), 'media'));
    await mediaDir.create(recursive: true);
    final filename =
        '${DateTime.now().millisecondsSinceEpoch}${p.extension(image.path)}';
    final saved = await File(image.path).copy(p.join(mediaDir.path, filename));
    if (mounted) setState(() => _mediaPath = saved.path);
  }

  void _addNewTag(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final lower = trimmed.toLowerCase();
    final exists = _newTagNames.any((n) => n.toLowerCase() == lower);
    if (!exists) setState(() => _newTagNames.add(trimmed));
  }

  Future<void> _save() async {
    setState(() => _submitted = true);
    final title = _titleController.text.trim();
    if (title.isEmpty || title.length > _kMaxTitleLength || _location == null) {
      return;
    }
    if (_categoryId == null || _groupId == null) {
      _toast('Pick a category and a group.');
      return;
    }
    if (_end.isBefore(_start)) {
      _toast('End must be after the start.');
      return;
    }

    final original = widget.event;
    final event = Event(
      id: original?.id ?? 0,
      title: title,
      description: _descriptionController.text.trim(),
      categoryId: _categoryId!,
      startdate: _start,
      enddate: _end,
      mediapath: _mediaPath ?? '',
      createdById: original?.createdById ?? _kPlaceholderCreatorId,
      groupId: _groupId!,
      lat: _location!.latitude.toStringAsFixed(5),
      lng: _location!.longitude.toStringAsFixed(5),
      createdAt: original?.createdAt,
    );

    setState(() => _saving = true);
    final ctrl = context.read<MainController>();
    if (_isEditing) {
      await ctrl.updateEvent(
        event,
        tagIds: _selectedTagIds.toList(),
        newTagNames: _newTagNames,
      );
    } else {
      await ctrl.createEvent(
        event,
        tagIds: _selectedTagIds.toList(),
        newTagNames: _newTagNames,
      );
    }
    widget.onDone();
  }

  void _toast(String message) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(message)));

  String? get _titleError {
    if (!_submitted) return null;
    final title = _titleController.text.trim();
    if (title.isEmpty) return 'Title is required.';
    if (title.length > _kMaxTitleLength) {
      return 'Title must be $_kMaxTitleLength characters or fewer.';
    }
    return null;
  }

  String? get _locationError =>
      _submitted && _location == null ? 'Tap the map to set a location.' : null;

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<MainController>();
    final groups = ctrl.groups;
    final categories = ctrl.categories;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SheetFieldLabel(
                  'Title',
                  child: TextField(
                    controller: _titleController,
                    maxLength: _kMaxTitleLength,
                    textCapitalization: TextCapitalization.sentences,
                    onChanged: (_) {
                      if (_submitted) setState(() {});
                    },
                    decoration: sheetInputDecoration(
                      'Event title',
                      errorText: _titleError,
                    ),
                  ),
                ),
                SheetFieldLabel(
                  'Description',
                  child: TextField(
                    controller: _descriptionController,
                    maxLength: 300,
                    maxLines: 3,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: sheetInputDecoration('What is happening?'),
                  ),
                ),
                SheetFieldLabel(
                  'Category',
                  child: KeyedSubtree(
                    key: ValueKey(_categoryId),
                    child: _intDropdown(
                      hint: 'Select category',
                      value: _categoryId,
                      items: [
                        for (final c in categories)
                          DropdownMenuItem(value: c.id, child: Text(c.name)),
                      ],
                      onChanged: (v) => setState(() => _categoryId = v),
                    ),
                  ),
                ),
                SheetFieldLabel(
                  'Group',
                  child: KeyedSubtree(
                    key: ValueKey(_groupId),
                    child: _intDropdown(
                      hint: 'Select group',
                      value: _groupId,
                      items: [
                        for (final g in groups)
                          DropdownMenuItem(
                            value: g.id,
                            child: _GroupItem(group: g),
                          ),
                      ],
                      onChanged: (v) => setState(() => _groupId = v),
                    ),
                  ),
                ),
                SheetFieldLabel(
                  'Start',
                  child: _DateTimeField(
                    value: _start,
                    onTap: () => _pickDateTime(isStart: true),
                  ),
                ),
                SheetFieldLabel(
                  'End',
                  child: _DateTimeField(
                    value: _end,
                    onTap: () => _pickDateTime(isStart: false),
                  ),
                ),
                SheetFieldLabel(
                  'Location',
                  child: LocationField(
                    location: _location,
                    errorText: _locationError,
                    onChanged: (p) => setState(() => _location = p),
                  ),
                ),
                SheetFieldLabel(
                  'Tags (${_selectedTagIds.length + _newTagNames.length})',
                  child: _TagField(
                    selectedTagIds: _selectedTagIds,
                    newTagNames: _newTagNames,
                    onAddExisting: (id) =>
                        setState(() => _selectedTagIds.add(id)),
                    onAddNew: _addNewTag,
                    onRemoveExisting: (id) =>
                        setState(() => _selectedTagIds.remove(id)),
                    onRemoveNew: (name) =>
                        setState(() => _newTagNames.remove(name)),
                  ),
                ),
                SheetFieldLabel(
                  'Media',
                  child: _MediaField(
                    path: _mediaPath,
                    onPick: _pickMedia,
                    onClear: () => setState(() => _mediaPath = null),
                  ),
                ),
              ],
            ),
          ),
        ),
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.all(20),
          child: SheetSubmitButton(
            label: _isEditing ? 'Save Changes' : 'Create Event',
            busy: _saving,
            onPressed: _save,
          ),
        ),
      ],
    );
  }
}

Widget _intDropdown({
  required String hint,
  required int? value,
  required List<DropdownMenuItem<int>> items,
  required ValueChanged<int?> onChanged,
}) => DropdownButtonFormField<int>(
  initialValue: value,
  isExpanded: true,
  decoration: sheetInputDecoration(hint),
  items: items,
  onChanged: onChanged,
);

class _GroupItem extends StatelessWidget {
  const _GroupItem({required this.group});

  final Group group;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: group.color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Text(group.name),
      ],
    );
  }
}

class _DateTimeField extends StatelessWidget {
  const _DateTimeField({required this.value, required this.onTap});

  final DateTime value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.sheetBorder),
        ),
        child: Row(
          children: [
            const Icon(Icons.event, size: 18, color: AppColors.sheetMuted),
            const SizedBox(width: 10),
            Text(
              _fmtDateTime(value),
              style: const TextStyle(fontSize: 14, color: AppColors.sheetText),
            ),
          ],
        ),
      ),
    );
  }
}

class _MediaField extends StatelessWidget {
  const _MediaField({
    required this.path,
    required this.onPick,
    required this.onClear,
  });

  final String? path;
  final VoidCallback onPick;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        OutlinedButton.icon(
          onPressed: onPick,
          icon: const Icon(Icons.image_outlined, size: 18),
          label: Text(path == null ? 'Upload image' : 'Replace'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.purple,
            side: const BorderSide(color: AppColors.sheetBorder),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
        const SizedBox(width: 10),
        if (path != null)
          Expanded(
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    p.basename(path!),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.sheetText,
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: onClear,
                  child: const Icon(
                    Icons.close,
                    size: 16,
                    color: AppColors.sheetMuted,
                  ),
                ),
              ],
            ),
          )
        else
          const Expanded(
            child: Text(
              'No image selected',
              style: TextStyle(fontSize: 13, color: AppColors.sheetMuted),
            ),
          ),
      ],
    );
  }
}

class _TagOption {
  const _TagOption.existing(Tag this.tag) : createName = null;
  const _TagOption.create(String this.createName) : tag = null;

  final Tag? tag;
  final String? createName;

  bool get isCreate => tag == null;
  String get label => tag?.name ?? createName!;
}

class _TagField extends StatelessWidget {
  const _TagField({
    required this.selectedTagIds,
    required this.newTagNames,
    required this.onAddExisting,
    required this.onAddNew,
    required this.onRemoveExisting,
    required this.onRemoveNew,
  });

  final Set<int> selectedTagIds;
  final List<String> newTagNames;
  final void Function(int) onAddExisting;
  final void Function(String) onAddNew;
  final void Function(int) onRemoveExisting;
  final void Function(String) onRemoveNew;

  @override
  Widget build(BuildContext context) {
    final allTags = context.watch<MainController>().tags;
    final selectedExisting = allTags
        .where((t) => selectedTagIds.contains(t.id))
        .toList();
    final available = allTags
        .where((t) => !selectedTagIds.contains(t.id))
        .toList();
    final takenNames = <String>{
      ...allTags.map((t) => t.name.toLowerCase()),
      ...newTagNames.map((n) => n.toLowerCase()),
    };
    final hasChips = selectedExisting.isNotEmpty || newTagNames.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SearchableDropdown<_TagOption>(
          refreshKey: Object.hashAll([...selectedTagIds, ...newTagNames]),
          hintText: 'Search or add a tag…',
          maxWidth: _kSheetWidth - 40,
          optionsBuilder: (query) {
            final lower = query.toLowerCase();
            final matches = available
                .where(
                  (t) => lower.isEmpty || t.name.toLowerCase().contains(lower),
                )
                .map(_TagOption.existing)
                .toList();
            // Offer "Add <query>" when the typed name isn't already a tag.
            if (query.isNotEmpty && !takenNames.contains(lower)) {
              matches.insert(0, _TagOption.create(query));
            }
            return matches;
          },
          displayStringForOption: (o) => o.label,
          onSelected: (o) {
            if (o.isCreate) {
              onAddNew(o.createName!);
            } else {
              onAddExisting(o.tag!.id);
            }
          },
          optionBuilder: (context, o) => o.isCreate
              ? Row(
                  children: [
                    const Icon(Icons.add, size: 16, color: AppColors.purple),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Add "${o.createName}"',
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.purple,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                )
              : Text(
                  o.label,
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.sheetText,
                  ),
                ),
        ),
        if (hasChips) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final t in selectedExisting)
                SheetChip(
                  key: ValueKey('tag-${t.id}'),
                  label: t.name,
                  onDeleted: () => onRemoveExisting(t.id),
                ),
              for (final name in newTagNames)
                SheetChip(
                  key: ValueKey('new-$name'),
                  label: name,
                  isNew: true,
                  onDeleted: () => onRemoveNew(name),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
