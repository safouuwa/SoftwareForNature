import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart' as fm;
import 'package:latlong2/latlong.dart';

import '../utilities/utilities.dart';
import 'side_sheet/side_sheet.dart';

/// Location picker for the event sheet: a tap-to-pin map with a toggle to enter
/// latitude/longitude manually, plus a readout line below.
class LocationField extends StatefulWidget {
  const LocationField({
    super.key,
    required this.location,
    required this.errorText,
    required this.onChanged,
  });

  final LatLng? location;
  final String? errorText;
  final ValueChanged<LatLng> onChanged;

  @override
  State<LocationField> createState() => _LocationFieldState();
}

class _LocationFieldState extends State<LocationField> {
  // false → tap-to-pin map, true → manual lat/lng text fields.
  bool _manual = false;
  late final TextEditingController _latController;
  late final TextEditingController _lngController;

  @override
  void initState() {
    super.initState();
    _latController =
        TextEditingController(text: _format(widget.location?.latitude));
    _lngController =
        TextEditingController(text: _format(widget.location?.longitude));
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
              foregroundColor: AppColors.purple,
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
                  keyboardType: const TextInputType.numberWithOptions(
                      signed: true, decimal: true),
                  onChanged: (_) => _onManualChanged(),
                  decoration: sheetInputDecoration('Latitude'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _lngController,
                  keyboardType: const TextInputType.numberWithOptions(
                      signed: true, decimal: true),
                  onChanged: (_) => _onManualChanged(),
                  decoration: sheetInputDecoration('Longitude'),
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
                ? AppColors.sheetError
                : AppColors.sheetReadout,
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
          border: Border.all(color: AppColors.sheetBorder),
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
                      color: AppColors.sheetError,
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
