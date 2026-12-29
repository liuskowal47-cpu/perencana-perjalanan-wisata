import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/participant.dart';
import '../models/trip.dart';
import '../providers/trip_provider.dart';
import '../services/formatters.dart';
import '../services/trip_calculator.dart';
import '../theme/app_theme.dart';

class TripFormScreen extends StatefulWidget {
  final Trip? existingTrip;
  final List<Participant>? existingParticipants;

  const TripFormScreen({
    super.key,
    this.existingTrip,
    this.existingParticipants,
  });

  bool get isEditing => existingTrip != null;

  @override
  State<TripFormScreen> createState() => _TripFormScreenState();
}

class _TripFormScreenState extends State<TripFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _destinationController;
  late final TextEditingController _budgetController;
  final List<TextEditingController> _participantControllers = [];

  late DateTime _startDate;
  late DateTime _endDate;
  bool _isSaving = false;
  String? _formError;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingTrip;
    final today = DateTime.now();
    final cleanToday = DateTime(today.year, today.month, today.day);

    _destinationController = TextEditingController(
      text: existing?.destination ?? '',
    );
    _budgetController = TextEditingController(
      text: existing != null ? existing.budget.toString() : '',
    );
    _startDate = existing?.startDate ?? cleanToday;
    _endDate = existing?.endDate ?? cleanToday.add(const Duration(days: 2));

    final initialParticipants = widget.existingParticipants;
    if (initialParticipants != null && initialParticipants.isNotEmpty) {
      for (final participant in initialParticipants) {
        _participantControllers.add(
          TextEditingController(text: participant.name),
        );
      }
    } else {
      _participantControllers.add(TextEditingController());
    }
  }

  @override
  void dispose() {
    _destinationController.dispose();
    _budgetController.dispose();
    for (final controller in _participantControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate({required bool isStart}) async {
    final initial = isStart ? _startDate : _endDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      helpText: isStart ? 'Pilih Tanggal Mulai' : 'Pilih Tanggal Selesai',
    );
    if (picked == null) return;
    setState(() {
      _formError = null;
      if (isStart) {
        _startDate = picked;
      } else {
        _endDate = picked;
      }
    });
  }

  void _addParticipantField() {
    setState(() {
      _formError = null;
      _participantControllers.add(TextEditingController());
    });
  }

  void _removeParticipantField(int index) {
    if (_participantControllers.length <= 1) {
      setState(() {
        _formError = 'Minimal harus ada 1 peserta perjalanan.';
      });
      return;
    }
    final removed = _participantControllers.removeAt(index);
    removed.dispose();
    setState(() => _formError = null);
  }

  Future<void> _submit() async {
    setState(() => _formError = null);

    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (!TripCalculator.isValidTripDateRange(_startDate, _endDate)) {
      setState(() {
        _formError =
            'Tanggal selesai tidak boleh lebih awal daripada tanggal mulai.';
      });
      return;
    }

    final budget = TripCalculator.parsePositiveRupiah(_budgetController.text);
    if (budget == null) {
      setState(() {
        _formError = 'Anggaran harus berupa angka lebih besar dari Rp0.';
      });
      return;
    }

    final participantNames = _participantControllers
        .map((c) => c.text.trim())
        .where((name) => name.isNotEmpty)
        .toList();

    if (participantNames.isEmpty) {
      setState(() {
        _formError = 'Minimal harus ada 1 peserta perjalanan.';
      });
      return;
    }

    setState(() => _isSaving = true);
    final provider = context.read<TripProvider>();
    final String? error;
    if (widget.isEditing) {
      error = await provider.updateTrip(
        trip: widget.existingTrip!.copyWith(
          destination: _destinationController.text.trim(),
          startDate: _startDate,
          endDate: _endDate,
          budget: budget,
        ),
        participantNames: participantNames,
      );
    } else {
      error = await provider.createTrip(
        destination: _destinationController.text.trim(),
        startDate: _startDate,
        endDate: _endDate,
        budget: budget,
        participantNames: participantNames,
      );
    }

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
              ? 'Data perjalanan berhasil diperbarui.'
              : 'Perjalanan baru berhasil disimpan.',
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
    final isRangeValid = TripCalculator.isValidTripDateRange(
      _startDate,
      _endDate,
    );
    final dayCount = isRangeValid
        ? TripCalculator.calculateTripDays(_startDate, _endDate)
        : null;
    final thresholdPercent =
        (TripCalculator.budgetWarningThreshold * 100).round();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isEditing ? 'Ubah Perjalanan' : 'Buat Perjalanan',
        ),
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
                if (_formError != null) ...[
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
                  const SizedBox(height: 16),
                ],
                TextFormField(
                  controller: _destinationController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Tujuan Perjalanan',
                    hintText: 'Contoh: Ubud & Nusa Penida',
                    prefixIcon: Icon(Icons.location_on_outlined),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Tujuan perjalanan wajib diisi.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                // Kartu Rentang Tanggal Perjalanan sesuai desain FigCraft
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Jadwal keberangkatan & pulang',
                          style: theme.textTheme.labelMedium,
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _JourneyDateTap(
                                label: 'Mulai',
                                value: AppFormatters.formatDateShort(_startDate),
                                alignEnd: false,
                                onTap: () => _pickDate(isStart: true),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: isRangeValid
                                      ? semantic.oceanTint
                                      : colors.errorContainer,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  isRangeValid ? '$dayCount Hari' : 'Tidak valid',
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: isRangeValid
                                        ? colors.primary
                                        : colors.onErrorContainer,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: _JourneyDateTap(
                                label: 'Selesai',
                                value: AppFormatters.formatDateShort(_endDate),
                                alignEnd: true,
                                hasError: !isRangeValid,
                                onTap: () => _pickDate(isStart: false),
                              ),
                            ),
                          ],
                        ),
                        if (!isRangeValid) ...[
                          const SizedBox(height: 10),
                          Text(
                            'Tanggal selesai lebih awal daripada tanggal mulai.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onErrorContainer,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _budgetController,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    labelText: 'Anggaran Perjalanan (IDR)',
                    hintText: 'Contoh: 3000000',
                    prefixIcon: const Icon(Icons.receipt_long_outlined),
                    prefixText: 'Rp ',
                    helperText:
                        'Peringatan muncul otomatis saat pengeluaran melewati $thresholdPercent%.',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Anggaran perjalanan wajib diisi.';
                    }
                    final parsed = TripCalculator.parsePositiveRupiah(value);
                    if (parsed == null) {
                      return 'Anggaran harus berupa angka lebih besar dari Rp0.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Peserta perjalanan (${_participantControllers.length})',
                            style: theme.textTheme.titleSmall,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Minimal ${TripCalculator.minimumParticipants} orang untuk pembagian biaya.',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(
                        backgroundColor: semantic.oceanTint,
                        foregroundColor: colors.primary,
                        minimumSize: const Size(48, 48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: _addParticipantField,
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Tambah'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ...List.generate(_participantControllers.length, (index) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _participantControllers[index],
                            textInputAction: TextInputAction.next,
                            decoration: InputDecoration(
                              labelText: 'Peserta ${index + 1}',
                              hintText: 'Contoh: Peserta ${index + 1}',
                              prefixIcon: const Icon(Icons.person_outline),
                            ),
                            validator: (value) {
                              final hasAnyName = _participantControllers.any(
                                (c) => c.text.trim().isNotEmpty,
                              );
                              if (!hasAnyName && index == 0) {
                                return 'Minimal 1 nama peserta wajib diisi.';
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 6),
                        IconButton(
                          tooltip: 'Hapus peserta ${index + 1}',
                          onPressed: () => _removeParticipantField(index),
                          icon: Icon(
                            Icons.close,
                            size: 20,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 20),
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
                    widget.isEditing
                        ? 'Simpan Perubahan'
                        : 'Simpan Perjalanan',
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

class _JourneyDateTap extends StatelessWidget {
  final String label;
  final String value;
  final bool alignEnd;
  final bool hasError;
  final VoidCallback onTap;

  const _JourneyDateTap({
    required this.label,
    required this.value,
    required this.alignEnd,
    this.hasError = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          child: Column(
            crossAxisAlignment:
                alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(label, style: theme.textTheme.bodySmall),
              const SizedBox(height: 2),
              Text(
                value,
                textAlign: alignEnd ? TextAlign.right : TextAlign.left,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: hasError ? colors.onErrorContainer : colors.onSurface,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
