import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart' as fm;
import 'package:latlong2/latlong.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';

import '../controllers/event_controller.dart';
import '../controllers/group_controller.dart';
import '../models/models.dart';
import '../utilities/utilities.dart';

const _kSheetWidth = 380.0;
const _kPurple = AppColors.purple;
const _kBorder = Color(0xFFE2E8F0);
const _kLabel = Color(0xFF475569);

// Until there's an authenticated user, every event is attributed to this id.
// TODO: replace with the signed-in user once auth exists.
const _kPlaceholderCreatorId = 1;

void showEventSideSheet(BuildContext context) {
  showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close',
    barrierColor: Colors.black26,
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (_, __, ___) => const _EventSideSheet(),
    transitionBuilder: (_, anim, __, child) => SlideTransition(
      position: Tween(begin: const Offset(1, 0), end: Offset.zero).animate(
        CurvedAnimation(parent: anim, curve: Curves.easeOut),
      ),
      child: child,
    ),
  );
}

OutlineInputBorder _inputBorder(Color color, {double width = 1}) =>
    OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide(color: color, width: width),
    );

/// The shared text-field look used by every input in this sheet.
InputDecoration _fieldDecoration(
  String hint, {
  String? errorText,
  Widget? prefixIcon,
}) =>
    InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFFCBD5E1)),
      errorText: errorText,
      prefixIcon: prefixIcon,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: _inputBorder(_kBorder),
      enabledBorder: _inputBorder(_kBorder),
      focusedBorder: _inputBorder(_kPurple, width: 1.5),
    );

String _fmtDateTime(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${d.year}-${two(d.month)}-${two(d.day)}  ${two(d.hour)}:${two(d.minute)}';
}

// ── Sheet root ─────────────────────────────────────────────────────────────

class _EventSideSheet extends StatelessWidget {
  const _EventSideSheet();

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
                _SheetHeader(onClose: () => Navigator.of(context).pop()),
                const Divider(height: 1),
                Expanded(
                  child: _EventForm(
                    onDone: () => Navigator.of(context).pop(),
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
  const _SheetHeader({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          const Icon(Icons.add_location_alt_outlined, size: 20, color: _kPurple),
          const SizedBox(width: 10),
          const Text(
            'Create Event',
            style: TextStyle(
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

// ── Create form ──────────────────────────────────────────────────────────────

class _EventForm extends StatefulWidget {
  const _EventForm({required this.onDone});

  final VoidCallback onDone;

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

  // Field errors are derived from these two flags rather than stored, so they
  // can't drift out of sync: nothing is shown until the user tries to save.
  bool _submitted = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final eventCtrl = context.read<EventController>();
    final groupCtrl = context.read<GroupController>();
    _categoryId =
        eventCtrl.categories.isNotEmpty ? eventCtrl.categories.first.id : null;
    _groupId = groupCtrl.groups.isNotEmpty ? groupCtrl.groups.first.id : null;
    _start = DateTime.now();
    _end = _start.add(const Duration(hours: 2));
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime({required bool isStart}) async {
    final initial = isStart ? _start : _end;
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (!mounted) return;
    final picked = DateTime(
      date.year,
      date.month,
      date.day,
      time?.hour ?? initial.hour,
      time?.minute ?? initial.minute,
    );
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
    final result = await FilePicker.platform.pickFiles(type: FileType.image);
    final path = result?.files.single.path;
    if (path != null) setState(() => _mediaPath = path);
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

    // Title and location surface inline errors (see [_titleError]/[_locationError]).
    if (title.isEmpty || _location == null) return;
    if (_categoryId == null || _groupId == null) {
      _toast('Pick a category and a group.');
      return;
    }
    if (!_end.isAfter(_start)) {
      _toast('End must be after the start.');
      return;
    }

    final event = Event(
      id: 0,
      title: title,
      description: _descriptionController.text.trim(),
      categoryId: _categoryId!,
      startdate: _start,
      enddate: _end,
      mediapath: _mediaPath ?? '',
      createdById: _kPlaceholderCreatorId,
      groupId: _groupId!,
      lat: _location!.latitude.toStringAsFixed(5),
      lng: _location!.longitude.toStringAsFixed(5),
    );

    setState(() => _saving = true);
    await context.read<EventController>().createEvent(
          event,
          tagIds: _selectedTagIds.toList(),
          newTagNames: _newTagNames,
        );
    widget.onDone();
  }

  void _toast(String message) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(message)));

  String? get _titleError => _submitted && _titleController.text.trim().isEmpty
      ? 'Title is required.'
      : null;

  String? get _locationError =>
      _submitted && _location == null ? 'Tap the map to set a location.' : null;

  @override
  Widget build(BuildContext context) {
    final eventCtrl = context.watch<EventController>();
    final groups = context.watch<GroupController>().groups;
    final categories = eventCtrl.categories;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _LabeledField(
                  label: 'Title',
                  child: TextField(
                    controller: _titleController,
                    maxLength: 25,
                    textCapitalization: TextCapitalization.sentences,
                    // Refresh the inline error live once a save was attempted.
                    onChanged: (_) {
                      if (_submitted) setState(() {});
                    },
                    decoration:
                        _fieldDecoration('Event title', errorText: _titleError),
                  ),
                ),
                _LabeledField(
                  label: 'Description',
                  child: TextField(
                    controller: _descriptionController,
                    maxLength: 300,
                    maxLines: 3,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: _fieldDecoration('What is happening?'),
                  ),
                ),
                _LabeledField(
                  label: 'Category',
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
                _LabeledField(
                  label: 'Group',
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
                _LabeledField(
                  label: 'Start',
                  child: _DateTimeField(
                    value: _start,
                    onTap: () => _pickDateTime(isStart: true),
                  ),
                ),
                _LabeledField(
                  label: 'End',
                  child: _DateTimeField(
                    value: _end,
                    onTap: () => _pickDateTime(isStart: false),
                  ),
                ),
                _LabeledField(
                  label: 'Location',
                  child: _LocationField(
                    location: _location,
                    errorText: _locationError,
                    onChanged: (p) => setState(() => _location = p),
                  ),
                ),
                _LabeledField(
                  label:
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
                _LabeledField(
                  label: 'Media',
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
          child: _SubmitButton(busy: _saving, onPressed: _save),
        ),
      ],
    );
  }
}

/// A `DropdownButtonFormField<int>` with this sheet's shared styling.
Widget _intDropdown({
  required String hint,
  required int? value,
  required List<DropdownMenuItem<int>> items,
  required ValueChanged<int?> onChanged,
}) =>
    DropdownButtonFormField<int>(
      initialValue: value,
      isExpanded: true,
      decoration: _fieldDecoration(hint),
      items: items,
      onChanged: onChanged,
    );

/// A form label stacked above its [child] input, with consistent spacing.
class _LabeledField extends StatelessWidget {
  const _LabeledField({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: _kLabel,
            ),
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}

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
          decoration:
              BoxDecoration(color: group.color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Text(group.name),
      ],
    );
  }
}

class _SubmitButton extends StatelessWidget {
  const _SubmitButton({required this.busy, required this.onPressed});

  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: busy ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: _kPurple,
          foregroundColor: Colors.white,
          disabledBackgroundColor: const Color(0xFFCBD5E1),
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          elevation: 0,
        ),
        child: busy
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Text(
                'Create Event',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
      ),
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
          border: Border.all(color: _kBorder),
        ),
        child: Row(
          children: [
            const Icon(Icons.event, size: 18, color: Color(0xFF94A3B8)),
            const SizedBox(width: 10),
            Text(
              _fmtDateTime(value),
              style: const TextStyle(fontSize: 14, color: Color(0xFF334155)),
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
            foregroundColor: _kPurple,
            side: const BorderSide(color: _kBorder),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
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
                      color: Color(0xFF334155),
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: onClear,
                  child: const Icon(Icons.close,
                      size: 16, color: Color(0xFF94A3B8)),
                ),
              ],
            ),
          )
        else
          const Expanded(
            child: Text(
              'No image selected',
              style: TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
            ),
          ),
      ],
    );
  }
}

// ── Location field (tap-to-pin map + readout) ────────────────────────────────

class _LocationField extends StatefulWidget {
  const _LocationField({
    required this.location,
    required this.errorText,
    required this.onChanged,
  });

  final LatLng? location;
  final String? errorText;
  final ValueChanged<LatLng> onChanged;

  @override
  State<_LocationField> createState() => _LocationFieldState();
}

class _LocationFieldState extends State<_LocationField> {
  // false → tap-to-pin map, true → manual lat/lng text fields.
  bool _manual = false;
  late final TextEditingController _latController;
  late final TextEditingController _lngController;

  @override
  void initState() {
    super.initState();
    _latController = TextEditingController(text: _format(widget.location?.latitude));
    _lngController = TextEditingController(text: _format(widget.location?.longitude));
  }

  @override
  void dispose() {
    _latController.dispose();
    _lngController.dispose();
    super.dispose();
  }

  String _format(double? v) => v?.toStringAsFixed(5) ?? '';

  void _toggleMode() {
    setState(() {
      _manual = !_manual;
      if (_manual) {
        // Seed the text fields from whatever the map currently holds.
        _latController.text = _format(widget.location?.latitude);
        _lngController.text = _format(widget.location?.longitude);
      }
    });
  }

  void _onManualChanged() {
    final lat = double.tryParse(_latController.text.trim());
    final lng = double.tryParse(_lngController.text.trim());
    if (lat == null || lng == null) return;
    if (lat < -90 || lat > 90 || lng < -180 || lng > 180) return;
    widget.onChanged(LatLng(lat, lng));
  }

  @override
  Widget build(BuildContext context) {
    final location = widget.location;
    final readout = location != null
        ? 'Lat ${location.latitude.toStringAsFixed(5)}, '
            'Lng ${location.longitude.toStringAsFixed(5)}'
        : (widget.errorText ?? 'Tap the map to set a location.');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: _toggleMode,
            icon: Icon(_manual ? Icons.map_outlined : Icons.keyboard, size: 16),
            label: Text(_manual ? 'Map' : 'Input'),
            style: TextButton.styleFrom(
              foregroundColor: _kPurple,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ),
        ),
        const SizedBox(height: 8),
        if (_manual)
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _latController,
                  keyboardType:
                      const TextInputType.numberWithOptions(signed: true, decimal: true),
                  onChanged: (_) => _onManualChanged(),
                  decoration: _fieldDecoration('Latitude'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _lngController,
                  keyboardType:
                      const TextInputType.numberWithOptions(signed: true, decimal: true),
                  onChanged: (_) => _onManualChanged(),
                  decoration: _fieldDecoration('Longitude'),
                ),
              ),
            ],
          )
        else
          _LocationMap(value: location, onChanged: widget.onChanged),
        const SizedBox(height: 6),
        Text(
          readout,
          style: TextStyle(
            fontSize: 12,
            color: widget.errorText != null
                ? const Color(0xFFEF4444)
                : const Color(0xFF64748B),
          ),
        ),
      ],
    );
  }
}

class _LocationMap extends StatefulWidget {
  const _LocationMap({required this.value, required this.onChanged});

  final LatLng? value;
  final ValueChanged<LatLng> onChanged;

  @override
  State<_LocationMap> createState() => _LocationMapState();
}

class _LocationMapState extends State<_LocationMap> {
  final _map = fm.MapController();

  @override
  Widget build(BuildContext context) {
    final value = widget.value;
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: _kBorder),
        ),
        height: 180,
        child: fm.FlutterMap(
          mapController: _map,
          options: fm.MapOptions(
            initialCenter: value ?? const LatLng(20, 0),
            initialZoom: value != null ? 4 : 1,
            minZoom: 1,
            maxZoom: 18,
            onTap: (_, point) => widget.onChanged(point),
          ),
          children: [
            fm.TileLayer(
              urlTemplate: MapConfig.tileUrl,
              subdomains: MapConfig.tileSubdomains,
              userAgentPackageName: MapConfig.userAgentPackageName,
            ),
            if (value != null)
              fm.MarkerLayer(
                markers: [
                  fm.Marker(
                    point: value,
                    width: 36,
                    height: 36,
                    alignment: Alignment.topCenter,
                    child: const Icon(
                      Icons.location_on,
                      color: Color(0xFFEF4444),
                      size: 32,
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

// ── Tags (searchable dropdown + chips) ───────────────────────────────────────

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
    final selectedExisting = context
        .watch<EventController>()
        .tags
        .where((t) => selectedTagIds.contains(t.id))
        .toList();
    final hasChips = selectedExisting.isNotEmpty || newTagNames.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _TagSearchField(
          selectedTagIds: selectedTagIds,
          newTagNames: newTagNames,
          onAddExisting: onAddExisting,
          onAddNew: onAddNew,
        ),
        if (hasChips) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final t in selectedExisting)
                _TagChip(
                  key: ValueKey('tag-${t.id}'),
                  label: t.name,
                  onDeleted: () => onRemoveExisting(t.id),
                ),
              for (final name in newTagNames)
                _TagChip(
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

class _TagChip extends StatelessWidget {
  const _TagChip({
    super.key,
    required this.label,
    required this.onDeleted,
    this.isNew = false,
  });

  final String label;
  final VoidCallback onDeleted;
  final bool isNew;

  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar:
          isNew ? const Icon(Icons.add, size: 14, color: _kPurple) : null,
      label: Text(label),
      labelStyle: const TextStyle(fontSize: 13, color: Color(0xFF334155)),
      backgroundColor:
          isNew ? const Color(0xFFF3EEFE) : const Color(0xFFF1F5F9),
      side: BorderSide.none,
      onDeleted: onDeleted,
      deleteIconColor: const Color(0xFF94A3B8),
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.compact,
    );
  }
}

/// One row in the tag dropdown: an existing [tag], or a request to create a
/// brand-new tag named [createName].
class _TagOption {
  const _TagOption.existing(Tag this.tag) : createName = null;
  const _TagOption.create(String this.createName) : tag = null;

  final Tag? tag;
  final String? createName;

  bool get isCreate => tag == null;
  String get label => tag?.name ?? createName!;
}

class _TagSearchField extends StatefulWidget {
  const _TagSearchField({
    required this.selectedTagIds,
    required this.newTagNames,
    required this.onAddExisting,
    required this.onAddNew,
  });

  final Set<int> selectedTagIds;
  final List<String> newTagNames;
  final void Function(int) onAddExisting;
  final void Function(String) onAddNew;

  @override
  State<_TagSearchField> createState() => _TagSearchFieldState();
}

class _TagSearchFieldState extends State<_TagSearchField> {
  TextEditingController? _fieldController;

  @override
  Widget build(BuildContext context) {
    final tags = context.watch<EventController>().tags;
    final available =
        tags.where((t) => !widget.selectedTagIds.contains(t.id)).toList();
    final takenNames = <String>{
      ...tags.map((t) => t.name.toLowerCase()),
      ...widget.newTagNames.map((n) => n.toLowerCase()),
    };

    return Autocomplete<_TagOption>(
      // Autocomplete only re-runs optionsBuilder when the field text changes,
      // so without this key the dropdown's list would go stale after a tag is
      // added or removed. Re-keying on the current selection forces a refresh.
      key: ValueKey(
        Object.hashAll([...widget.selectedTagIds, ...widget.newTagNames]),
      ),
      optionsBuilder: (value) {
        final query = value.text.trim();
        final lower = query.toLowerCase();
        final matches = available
            .where((t) => lower.isEmpty || t.name.toLowerCase().contains(lower))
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
          widget.onAddNew(o.createName!);
        } else {
          widget.onAddExisting(o.tag!.id);
        }
        _fieldController?.clear();
        FocusManager.instance.primaryFocus?.unfocus();
      },
      fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
        _fieldController = controller;
        return TextField(
          controller: controller,
          focusNode: focusNode,
          decoration: _fieldDecoration(
            'Search or add a tag…',
            prefixIcon:
                const Icon(Icons.search, size: 18, color: Color(0xFF94A3B8)),
          ),
          // Enter selects the highlighted option (an existing tag, or the
          // "Add …" entry that appears first for a new name).
          onSubmitted: (_) => onFieldSubmitted(),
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
                itemBuilder: (context, i) => _TagOptionRow(
                  option: options.elementAt(i),
                  onTap: () => onSelected(options.elementAt(i)),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _TagOptionRow extends StatelessWidget {
  const _TagOptionRow({required this.option, required this.onTap});

  final _TagOption option;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: option.isCreate
            ? Row(
                children: [
                  const Icon(Icons.add, size: 16, color: _kPurple),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Add "${option.createName}"',
                      style: const TextStyle(
                        fontSize: 14,
                        color: _kPurple,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              )
            : Text(
                option.label,
                style: const TextStyle(fontSize: 14, color: Color(0xFF334155)),
              ),
      ),
    );
  }
}
