import 'package:material_ui/material_ui.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../models/activity.dart';
import '../models/trip.dart';
import '../providers/trip_provider.dart';
import '../services/formatters.dart';
import '../services/trip_calculator.dart';
import '../theme/app_theme.dart';
import 'trip_map_screen.dart';

class ActivityFormScreen extends StatefulWidget {
  final Trip trip;
  final Activity? existingActivity;

  const ActivityFormScreen({
    super.key,
    required this.trip,
    this.existingActivity,
  });

  bool get isEditing => existingActivity != null;

  @override
  State<ActivityFormScreen> createState() => _ActivityFormScreenState();
}

class _ActivityFormScreenState extends State<ActivityFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _locationController;

  late DateTime _selectedDate;
  late TimeOfDay _startTime;
  late TimeOfDay _endTime;
  double? _latitude;
  double? _longitude;
  bool _isSaving = false;
  String? _formError;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingActivity;
    _titleController = TextEditingController(text: existing?.title ?? '');
    _locationController = TextEditingController(text: existing?.location ?? '');
    _selectedDate = existing?.date ?? widget.trip.startDate;
    _startTime = existing != null
        ? _parseTimeOfDay(existing.startTime)
        : const TimeOfDay(hour: 9, minute: 0);
    _endTime = existing != null
        ? _parseTimeOfDay(existing.endTime)
        : const TimeOfDay(hour: 11, minute: 0);
    _latitude = existing?.latitude;
    _longitude = existing?.longitude;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  TimeOfDay _parseTimeOfDay(String hhmm) {
    final minutes = TripCalculator.parseTimeToMinutes(hhmm);
    return TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);
  }

  String _formatTimeOfDay(TimeOfDay time) {
    final h = time.hour.toString().padLeft(2, '0');
    final m = time.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: widget.trip.startDate.subtract(const Duration(days: 30)),
      lastDate: widget.trip.endDate.add(const Duration(days: 30)),
      helpText: 'Pilih Tanggal Kegiatan',
    );
    if (picked == null) return;
    setState(() {
      _formError = null;
      _selectedDate = picked;
    });
  }

  Future<void> _pickTime({required bool isStart}) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isStart ? _startTime : _endTime,
      helpText: isStart ? 'Pilih Jam Mulai' : 'Pilih Jam Selesai',
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: child!,
        );
      },
    );
    if (picked == null) return;
    setState(() {
      _formError = null;
      if (isStart) {
        _startTime = picked;
      } else {
        _endTime = picked;
      }
    });
  }

  Future<void> _pickMapCoordinates() async {
    final initial = (_latitude != null && _longitude != null)
        ? LatLng(_latitude!, _longitude!)
        : null;
    final selected = await Navigator.of(context).push<LatLng>(
      MaterialPageRoute(
        builder: (_) => LocationPickerScreen(initialPosition: initial),
      ),
    );
    if (selected == null) return;
    setState(() {
      _latitude = selected.latitude;
      _longitude = selected.longitude;
    });
  }

  Future<void> _submit() async {
    setState(() => _formError = null);
    if (!_formKey.currentState!.validate()) return;

    final startStr = _formatTimeOfDay(_startTime);
    final endStr = _formatTimeOfDay(_endTime);

    setState(() => _isSaving = true);
    final error = await context.read<TripProvider>().saveActivity(
      id: widget.existingActivity?.id,
      tripId: widget.trip.id!,
      title: _titleController.text.trim(),
      date: _selectedDate,
      startTime: startStr,
      endTime: endStr,
      location: _locationController.text.trim(),
      latitude: _latitude,
      longitude: _longitude,
    );

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (error != null) {
      setState(() => _formError = error);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          widget.isEditing
              ? 'Kegiatan berhasil diperbarui.'
              : 'Kegiatan berhasil ditambahkan ke jadwal.',
        ),
      ),
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final semantic = AppSemanticColors.of(context);
    final existingActivities = context.watch<TripProvider>().activities;

    final startStr = _formatTimeOfDay(_startTime);
    final endStr = _formatTimeOfDay(_endTime);
    final isDateValid = TripCalculator.isDateWithinTripRange(
      _selectedDate,
      widget.trip.startDate,
      widget.trip.endDate,
    );
    final isTimeValid = TripCalculator.isValidActivityTimeRange(
      startStr,
      endStr,
    );
    final conflict = isTimeValid
        ? TripCalculator.findConflictingActivity(
            existingActivities: existingActivities,
            date: _selectedDate,
            startTime: startStr,
            endTime: endStr,
            ignoreActivityId: widget.existingActivity?.id,
          )
        : null;

    final hasTimeConflict = conflict != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditing ? 'Ubah Kegiatan' : 'Tambah Kegiatan'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (conflict != null) ...[
                  // Kartu peringatan visual saat jadwal kegiatan bertumpuk
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: colors.errorContainer,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: colors.error.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.warning_amber_rounded,
                              color: colors.onErrorContainer,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Bentrok jadwal dengan ${conflict.title}',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  color: colors.onErrorContainer,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: colors.surface,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${AppFormatters.formatTimeDot(conflict.startTime)}'
                                ' - ${AppFormatters.formatTimeDot(conflict.endTime)}'
                                ' · ${conflict.title}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colors.primary,
                                  fontWeight: FontWeight.w600,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${AppFormatters.formatTimeDot(startStr)}'
                                ' - ${AppFormatters.formatTimeDot(endStr)}'
                                ' · ${_titleController.text.trim().isEmpty ? 'Kegiatan baru' : _titleController.text.trim()} (bertumpuk)',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colors.onErrorContainer,
                                  fontWeight: FontWeight.w600,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _formError ??
                              'Ubah jam mulai ke ${AppFormatters.formatTimeDot(conflict.endTime)} '
                                  'atau pilih hari lain untuk menyimpan.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onErrorContainer,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ] else if (_formError != null) ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: colors.errorContainer,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: colors.error.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          color: colors.onErrorContainer,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _formError!,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colors.onErrorContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                TextFormField(
                  controller: _titleController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Nama Kegiatan',
                    hintText: 'Contoh: Kunjungan Tegallalang',
                    prefixIcon: Icon(Icons.event_note_outlined),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Nama kegiatan wajib diisi.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                _PickerBox(
                  label:
                      'Tanggal (${AppFormatters.formatDateRange(widget.trip.startDate, widget.trip.endDate)})',
                  value: AppFormatters.formatDateFull(_selectedDate),
                  icon: Icons.calendar_today_outlined,
                  hasError: !isDateValid,
                  onTap: _pickDate,
                ),
                if (!isDateValid) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Tanggal ini berada di luar rentang perjalanan.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onErrorContainer,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _PickerBox(
                        label: 'Jam Mulai',
                        value: AppFormatters.formatTimeDot(startStr),
                        icon: Icons.access_time,
                        hasError: hasTimeConflict,
                        onTap: () => _pickTime(isStart: true),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _PickerBox(
                        label: 'Jam Selesai',
                        value: AppFormatters.formatTimeDot(endStr),
                        icon: Icons.access_time,
                        hasError: !isTimeValid || hasTimeConflict,
                        onTap: () => _pickTime(isStart: false),
                      ),
                    ),
                  ],
                ),
                if (!isTimeValid) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Jam selesai harus lebih besar daripada jam mulai.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onErrorContainer,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                TextFormField(
                  controller: _locationController,
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(
                    labelText: 'Nama Lokasi / Alamat (Opsional)',
                    hintText: 'Contoh: Gianyar, Bali',
                    prefixIcon: Icon(Icons.location_on_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                // Pratinjau Titik Peta OpenStreetMap
                Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: _pickMapCoordinates,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              color: semantic.oceanTint,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              Icons.location_on_outlined,
                              size: 24,
                              color: colors.primary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Titik peta OpenStreetMap',
                                  style: theme.textTheme.titleSmall,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  (_latitude != null && _longitude != null)
                                      ? '${_latitude!.toStringAsFixed(5)}, '
                                          '${_longitude!.toStringAsFixed(5)} · Ubah di peta'
                                      : 'Ketuk untuk memilih titik di peta (opsional)',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colors.primary,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (_latitude != null && _longitude != null)
                            IconButton(
                              tooltip: 'Hapus titik peta',
                              onPressed: () {
                                setState(() {
                                  _latitude = null;
                                  _longitude = null;
                                });
                              },
                              icon: Icon(
                                Icons.close,
                                size: 20,
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                FilledButton.icon(
                  onPressed: _isSaving ? null : _submit,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.check),
                  label: Text(
                    widget.isEditing ? 'Simpan Perubahan' : 'Simpan Kegiatan',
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

class _PickerBox extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final bool hasError;
  final VoidCallback onTap;

  const _PickerBox({
    required this.label,
    required this.value,
    required this.icon,
    this.hasError = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.labelMedium),
        const SizedBox(height: 4),
        Material(
          color: hasError ? colors.errorContainer : colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: hasError ? colors.error : colors.outlineVariant,
              width: hasError ? 1.5 : 1.2,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              child: Row(
                children: [
                  Icon(
                    icon,
                    size: 18,
                    color: hasError
                        ? colors.onErrorContainer
                        : colors.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      value,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: hasError
                            ? colors.onErrorContainer
                            : colors.onSurface,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
