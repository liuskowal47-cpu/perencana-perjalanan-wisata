import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../models/activity.dart';
import '../services/formatters.dart';
import '../theme/app_theme.dart';
import '../widgets/state_views.dart';

const LatLng _defaultIndonesiaCenter = LatLng(-8.4095, 115.1889);
const String _osmTileUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
const String _osmUserAgent = 'com.perencana.wisata.perencana_perjalanan_wisata';

class TripMapScreen extends StatefulWidget {
  final String destination;
  final List<Activity> activities;
  final Activity? initialFocusActivity;

  const TripMapScreen({
    super.key,
    required this.destination,
    required this.activities,
    this.initialFocusActivity,
  });

  @override
  State<TripMapScreen> createState() => _TripMapScreenState();
}

class _TripMapScreenState extends State<TripMapScreen> {
  final MapController _mapController = MapController();
  late List<Activity> _mapped;
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _mapped = widget.activities.where((a) => a.hasCoordinates).toList();
    if (widget.initialFocusActivity != null) {
      final idx = _mapped.indexWhere(
        (a) => a.id == widget.initialFocusActivity!.id,
      );
      if (idx >= 0) {
        _selectedIndex = idx;
      }
    }
  }

  void _focusActivity(int index) {
    final activity = _mapped[index];
    setState(() => _selectedIndex = index);
    _mapController.move(
      LatLng(activity.latitude!, activity.longitude!),
      14,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final semantic = AppSemanticColors.of(context);

    if (_mapped.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text('Peta: ${widget.destination}')),
        body: EmptyStateView(
          icon: Icons.map_outlined,
          title: 'Belum ada titik lokasi kegiatan',
          description:
              'Tambahkan koordinat melalui form kegiatan agar lokasi '
              'kunjungan tampil sebagai penanda pada peta OpenStreetMap.',
          actionLabel: 'Kembali ke Jadwal',
          onAction: () => Navigator.of(context).pop(),
        ),
      );
    }

    final selectedActivity = _mapped[_selectedIndex];
    final routePoints = _mapped
        .map((a) => LatLng(a.latitude!, a.longitude!))
        .toList();

    return Scaffold(
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: LatLng(
                selectedActivity.latitude!,
                selectedActivity.longitude!,
              ),
              initialZoom: 12.5,
            ),
            children: [
              TileLayer(
                urlTemplate: _osmTileUrl,
                userAgentPackageName: _osmUserAgent,
              ),
              if (routePoints.length >= 2)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: routePoints,
                      strokeWidth: 3,
                      color: colors.primary,
                    ),
                  ],
                ),
              MarkerLayer(
                markers: List.generate(_mapped.length, (index) {
                  final activity = _mapped[index];
                  final isSelected = index == _selectedIndex;
                  return Marker(
                    point: LatLng(
                      activity.latitude!,
                      activity.longitude!,
                    ),
                    width: 44,
                    height: 44,
                    child: Semantics(
                      button: true,
                      label: 'Lokasi ${activity.title}',
                      child: GestureDetector(
                        onTap: () => _focusActivity(index),
                        child: Container(
                          decoration: BoxDecoration(
                            color: isSelected
                                ? colors.primary
                                : semantic.chartSlate,
                            shape: BoxShape.circle,
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x33000000),
                                blurRadius: 8,
                                offset: Offset(0, 3),
                              ),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '${index + 1}',
                            style: TextStyle(
                              fontFamily: AppTheme.headingFont,
                              color: isSelected
                                  ? colors.onPrimary
                                  : semantic.chartOnSlate,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
              SimpleAttributionLayer.singleLink(
                text: 'OpenStreetMap contributors',
              ),
            ],
          ),
          // Floating Top Map Header (elevasi karena melayang di atas peta)
          Positioned(
            top: 0,
            left: 16,
            right: 16,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Material(
                  color: colors.surface,
                  elevation: 3,
                  shadowColor: const Color(0x26000000),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: colors.outlineVariant),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(6, 6, 14, 6),
                    child: Row(
                      children: [
                        IconButton(
                          tooltip: 'Kembali',
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.arrow_back, size: 20),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            widget.destination,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${_mapped.length} lokasi',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: colors.primary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          // Floating Bottom Stop Card dengan tab titik 44x44
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: SafeArea(
              top: false,
              child: Material(
                color: colors.surface,
                elevation: 4,
                shadowColor: const Color(0x2E000000),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: colors.outlineVariant),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: List.generate(_mapped.length, (i) {
                                  final active = i == _selectedIndex;
                                  return Padding(
                                    padding: EdgeInsets.only(
                                      right: i < _mapped.length - 1 ? 8 : 0,
                                    ),
                                    child: Material(
                                      color: active
                                          ? colors.primary
                                          : colors.surfaceContainerLow,
                                      borderRadius: BorderRadius.circular(12),
                                      clipBehavior: Clip.antiAlias,
                                      child: InkWell(
                                        onTap: () => _focusActivity(i),
                                        child: SizedBox(
                                          width: 44,
                                          height: 44,
                                          child: Center(
                                            child: Text(
                                              '${i + 1}',
                                              style: theme.textTheme.titleSmall
                                                  ?.copyWith(
                                                color: active
                                                    ? colors.onPrimary
                                                    : colors.onSurface,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                }),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Titik ${_selectedIndex + 1} dari ${_mapped.length}',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: colors.primary,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        selectedActivity.title,
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${AppFormatters.formatDateFull(selectedActivity.date)}'
                        ' · ${AppFormatters.formatTimeDot(selectedActivity.startTime)}'
                        ' - ${AppFormatters.formatTimeDot(selectedActivity.endTime)}'
                        '${selectedActivity.location != null && selectedActivity.location!.isNotEmpty ? ' · ${selectedActivity.location}' : ''}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class LocationPickerScreen extends StatefulWidget {
  final LatLng? initialPosition;

  const LocationPickerScreen({
    super.key,
    this.initialPosition,
  });

  @override
  State<LocationPickerScreen> createState() => _LocationPickerScreenState();
}

class _LocationPickerScreenState extends State<LocationPickerScreen> {
  late LatLng _selectedPosition;

  @override
  void initState() {
    super.initState();
    _selectedPosition = widget.initialPosition ?? _defaultIndonesiaCenter;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Pilih Titik Lokasi')),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: colors.surfaceContainerLow,
            child: Text(
              'Ketuk area pada peta untuk menentukan titik lokasi kegiatan.',
              style: theme.textTheme.bodySmall,
            ),
          ),
          Expanded(
            child: FlutterMap(
              options: MapOptions(
                initialCenter: _selectedPosition,
                initialZoom: widget.initialPosition != null ? 14 : 10,
                onTap: (_, latLng) {
                  setState(() => _selectedPosition = latLng);
                },
              ),
              children: [
                TileLayer(
                  urlTemplate: _osmTileUrl,
                  userAgentPackageName: _osmUserAgent,
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _selectedPosition,
                      width: 44,
                      height: 44,
                      child: Icon(
                        Icons.location_pin,
                        size: 42,
                        color: colors.primary,
                      ),
                    ),
                  ],
                ),
                SimpleAttributionLayer.singleLink(
                  text: 'OpenStreetMap contributors',
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colors.surface,
                border: Border(top: BorderSide(color: colors.outlineVariant)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Koordinat dipilih: '
                    '${_selectedPosition.latitude.toStringAsFixed(5)}, '
                    '${_selectedPosition.longitude.toStringAsFixed(5)}',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () =>
                        Navigator.of(context).pop(_selectedPosition),
                    icon: const Icon(Icons.check),
                    label: const Text('Gunakan Titik Ini'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
