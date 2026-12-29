import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/activity.dart';
import '../models/checklist_item.dart';
import '../models/expense.dart';
import '../models/trip.dart';
import '../providers/trip_provider.dart';
import '../services/formatters.dart';
import '../services/trip_calculator.dart';
import '../theme/app_theme.dart';
import '../widgets/activity_timeline_tile.dart';
import '../widgets/budget_summary_card.dart';
import '../widgets/donut_ring_gauge.dart';
import '../widgets/scenic_destination_cover.dart';
import '../widgets/state_views.dart';
import 'activity_form_screen.dart';
import 'expense_form_screen.dart';
import 'trip_form_screen.dart';
import 'trip_map_screen.dart';

class TripDetailScreen extends StatefulWidget {
  final int tripId;

  const TripDetailScreen({
    super.key,
    required this.tripId,
  });

  @override
  State<TripDetailScreen> createState() => _TripDetailScreenState();
}

class _TripDetailScreenState extends State<TripDetailScreen> {
  int _activeTab = 0;
  int? _selectedDayIndex;
  final TextEditingController _quickChecklistController =
      TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<TripProvider>().loadTripDetail(widget.tripId);
    });
  }

  @override
  void dispose() {
    _quickChecklistController.dispose();
    super.dispose();
  }

  Future<void> _openEditTrip(TripProvider provider) async {
    final trip = provider.selectedTrip;
    if (trip == null) return;
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => TripFormScreen(
          existingTrip: trip,
          existingParticipants: provider.participants,
        ),
      ),
    );
  }

  Future<void> _confirmDeleteTrip(Trip trip) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Perjalanan?'),
        content: Text(
          'Menghapus "${trip.destination}" akan menghapus seluruh peserta, '
          'kegiatan, pengeluaran, dan checklist terkait.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.secondary,
              foregroundColor: Theme.of(dialogContext).colorScheme.onSecondary,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    final error = await context.read<TripProvider>().deleteTrip(trip.id!);
    if (!mounted) return;
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Perjalanan "${trip.destination}" dihapus.')),
    );
    Navigator.of(context).pop();
  }

  Future<void> _openMap(
    Trip trip,
    List<Activity> activities, {
    Activity? focus,
  }) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TripMapScreen(
          destination: trip.destination,
          activities: activities,
          initialFocusActivity: focus,
        ),
      ),
    );
  }

  Future<void> _openActivityForm(Trip trip, {Activity? existing}) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ActivityFormScreen(
          trip: trip,
          existingActivity: existing,
        ),
      ),
    );
  }

  Future<void> _confirmDeleteActivity(Activity activity) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Kegiatan?'),
        content: Text('Hapus kegiatan "${activity.title}" dari jadwal?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.secondary,
              foregroundColor: Theme.of(dialogContext).colorScheme.onSecondary,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    final error = await context.read<TripProvider>().deleteActivity(
      activity.id!,
      activity.tripId,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(error ?? 'Kegiatan dihapus.')),
    );
  }

  Future<void> _openExpenseForm(int tripId, {Expense? existing}) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ExpenseFormScreen(
          tripId: tripId,
          existingExpense: existing,
        ),
      ),
    );
  }

  Future<void> _confirmDeleteExpense(Expense expense) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Pengeluaran?'),
        content: Text(
          'Hapus catatan ${expense.category} sebesar '
          '${AppFormatters.formatRupiah(expense.amount)}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.secondary,
              foregroundColor: Theme.of(dialogContext).colorScheme.onSecondary,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    final error = await context.read<TripProvider>().deleteExpense(
      expense.id!,
      expense.tripId,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(error ?? 'Pengeluaran dihapus.')),
    );
  }

  Future<void> _submitQuickChecklist(int tripId) async {
    final text = _quickChecklistController.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masukkan nama barang terlebih dahulu.')),
      );
      return;
    }
    final error = await context.read<TripProvider>().addChecklistItem(
      tripId,
      text,
    );
    if (!mounted) return;
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    _quickChecklistController.clear();
  }

  Future<void> _showChecklistItemDialog({
    required int tripId,
    required ChecklistItem existing,
  }) async {
    final controller = TextEditingController(text: existing.itemName);
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Ubah Nama Barang'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            autofocus: true,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(
              labelText: 'Nama Barang',
              hintText: 'Contoh: Jas hujan lipat',
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Nama barang wajib diisi.';
              }
              return null;
            },
            onFieldSubmitted: (_) {
              if (formKey.currentState!.validate()) {
                Navigator.of(dialogContext).pop(controller.text.trim());
              }
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.of(dialogContext).pop(controller.text.trim());
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    controller.dispose();
    if (saved == null || !mounted) return;

    final error = await context
        .read<TripProvider>()
        .updateChecklistItemName(existing, saved);

    if (!mounted) return;
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TripProvider>();
    final trip = provider.selectedTrip;

    return Scaffold(
      body: _buildBody(provider),
      floatingActionButton: trip == null ? null : _buildContextualFab(trip),
    );
  }

  // Tab Checklist tidak memakai FAB ganda karena sudah ada Quick Add inline.
  Widget? _buildContextualFab(Trip trip) {
    if (_activeTab == 0) {
      return FloatingActionButton.extended(
        onPressed: () => _openActivityForm(trip),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Kegiatan'),
      );
    }
    if (_activeTab == 1) {
      return FloatingActionButton.extended(
        onPressed: () => _openExpenseForm(trip.id!),
        icon: const Icon(Icons.add),
        label: const Text('Catat Pengeluaran'),
      );
    }
    return null;
  }

  Widget _buildBody(TripProvider provider) {
    if (provider.isLoadingDetail && provider.selectedTrip == null) {
      return const SafeArea(
        child: LoadingStateView(message: 'Memuat detail perjalanan...'),
      );
    }

    if (provider.detailError != null && provider.selectedTrip == null) {
      return SafeArea(
        child: ErrorStateView(
          title: 'Detail perjalanan gagal dimuat',
          message: provider.detailError!,
          retryLabel: 'Muat Ulang Detail',
          onRetry: () => provider.loadTripDetail(widget.tripId),
        ),
      );
    }

    final trip = provider.selectedTrip;
    if (trip == null) {
      return SafeArea(
        child: ErrorStateView(
          title: 'Perjalanan tidak ditemukan',
          message: 'Data perjalanan tidak tersedia atau sudah dihapus.',
          retryLabel: 'Muat Ulang Detail',
          onRetry: () => provider.loadTripDetail(widget.tripId),
        ),
      );
    }

    final participantNames = provider.participants.map((p) => p.name).join(', ');

    return Column(
      children: [
        if (_activeTab == 0)
          _buildScenicHeroHeader(trip, provider, participantNames)
        else
          _buildMediumAppBar(trip, provider),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: _buildSegmentedTabs(provider),
        ),
        Expanded(
          child: IndexedStack(
            index: _activeTab,
            children: [
              _buildScheduleTab(trip, provider),
              _buildBudgetTab(trip, provider),
              _buildChecklistTab(trip, provider),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildScenicHeroHeader(
    Trip trip,
    TripProvider provider,
    String participantNames,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final variant = pickScenicVariant(trip.destination);
    final statusBg = variant == ScenicVariant.coastal
        ? (isDark ? const Color(0xFF0C4A6E) : const Color(0xFF155E75))
        : (isDark ? const Color(0xFF7C2D12) : const Color(0xFF9A3412));

    final subtitle =
        '${AppFormatters.formatDateRange(trip.startDate, trip.endDate)}'
        ' · ${trip.totalDays} hari'
        '${participantNames.isNotEmpty ? ' · $participantNames' : ''}';

    return Container(
      color: statusBg,
      child: SafeArea(
        bottom: false,
        child: ScenicDestinationCover(
          title: trip.destination,
          subtitle: subtitle,
          variant: variant,
          minHeight: 164,
          topBar: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              CoverCircleActionButton(
                icon: Icons.arrow_back,
                tooltip: 'Kembali',
                onPressed: () => Navigator.of(context).pop(),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CoverCircleActionButton(
                    icon: Icons.map_outlined,
                    tooltip: 'Peta Lokasi Kegiatan',
                    onPressed: () => _openMap(trip, provider.activities),
                  ),
                  const SizedBox(width: 8),
                  CoverCircleActionButton(
                    icon: Icons.edit_outlined,
                    tooltip: 'Ubah Perjalanan',
                    onPressed: () => _openEditTrip(provider),
                  ),
                  const SizedBox(width: 8),
                  CoverCircleActionButton(
                    icon: Icons.delete_outline,
                    tooltip: 'Hapus Perjalanan',
                    onPressed: () => _confirmDeleteTrip(trip),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Material 3 Medium Top App Bar 2 baris agar tombol 44x44 lega dan judul tidak terpotong.
  Widget _buildMediumAppBar(Trip trip, TripProvider provider) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    Widget actionSquare(IconData icon, String tooltip, VoidCallback onTap) {
      return Material(
        color: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: colors.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: IconButton(
          tooltip: tooltip,
          onPressed: onTap,
          icon: Icon(icon, size: 20, color: colors.onSurface),
        ),
      );
    }

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                actionSquare(
                  Icons.arrow_back,
                  'Kembali',
                  () => Navigator.of(context).pop(),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    actionSquare(
                      Icons.map_outlined,
                      'Peta Lokasi Kegiatan',
                      () => _openMap(trip, provider.activities),
                    ),
                    const SizedBox(width: 8),
                    actionSquare(
                      Icons.edit_outlined,
                      'Ubah Perjalanan',
                      () => _openEditTrip(provider),
                    ),
                    const SizedBox(width: 8),
                    actionSquare(
                      Icons.delete_outline,
                      'Hapus Perjalanan',
                      () => _confirmDeleteTrip(trip),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(
                  child: Text(
                    trip.destination,
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${trip.totalDays} hari',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSegmentedTabs(TripProvider provider) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tabs = [
      ('Jadwal', provider.activities.length),
      ('Anggaran', provider.expenses.length),
      ('Checklist', provider.checklistItems.length),
    ];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: List.generate(tabs.length, (index) {
          final isActive = _activeTab == index;
          final (label, _) = tabs[index];
          return Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: index < tabs.length - 1 ? 4 : 0),
              child: Semantics(
                button: true,
                selected: isActive,
                label: 'Tab $label',
                child: Material(
                  color: isActive ? colors.surface : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => setState(() => _activeTab = index),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 44),
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 8,
                      ),
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontFamily: isActive
                              ? AppTheme.headingFont
                              : AppTheme.bodyFont,
                          fontWeight:
                              isActive ? FontWeight.w600 : FontWeight.w400,
                          color: isActive
                              ? colors.primary
                              : colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildScheduleTab(Trip trip, TripProvider provider) {
    final grouped = provider.groupedActivities;
    if (grouped.isEmpty) {
      return EmptyStateView(
        icon: Icons.event_note_outlined,
        title: 'Jadwal kegiatan masih kosong',
        description:
            'Tambahkan agenda harian pada rentang '
            '${AppFormatters.formatDateRange(trip.startDate, trip.endDate)}. '
            'Sistem otomatis mencegah jadwal bentrok pada hari yang sama.',
        actionLabel: 'Tambah Kegiatan',
        onAction: () => _openActivityForm(trip),
      );
    }

    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final allDays = List.generate(
      trip.totalDays,
      (i) => DateTime(
        trip.startDate.year,
        trip.startDate.month,
        trip.startDate.day + i,
      ),
    );

    final validSelectedDay =
        (_selectedDayIndex != null && _selectedDayIndex! < allDays.length)
            ? _selectedDayIndex
            : null;

    final filteredEntries = validSelectedDay == null
        ? grouped.entries.toList()
        : grouped.entries
            .where((entry) => entry.key == allDays[validSelectedDay])
            .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
      children: [
        // Day-Selector Strip horizontal
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _DayPill(
                topLabel: 'Semua',
                bottomLabel: '${provider.activities.length} agenda',
                isActive: validSelectedDay == null,
                onTap: () => setState(() => _selectedDayIndex = null),
              ),
              const SizedBox(width: 8),
              ...List.generate(allDays.length, (i) {
                final dayDate = allDays[i];
                final dateShort = AppFormatters.formatDateShort(dayDate)
                    .split(' ')
                    .take(2)
                    .join(' ');
                return Padding(
                  padding: EdgeInsets.only(
                    right: i < allDays.length - 1 ? 8 : 0,
                  ),
                  child: _DayPill(
                    topLabel: 'Hari ${i + 1}',
                    bottomLabel: dateShort,
                    isActive: validSelectedDay == i,
                    onTap: () => setState(() => _selectedDayIndex = i),
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (filteredEntries.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Text(
                    'Belum ada kegiatan pada Hari ${validSelectedDay! + 1}',
                    style: theme.textTheme.titleSmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    AppFormatters.formatDateFull(allDays[validSelectedDay]),
                    style: theme.textTheme.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          )
        else
          ...filteredEntries.map((entry) {
            final date = entry.key;
            final activities = entry.value;
            final dayNumber =
                TripCalculator.calculateTripDays(trip.startDate, date);
            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: colors.primary,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Hari $dayNumber',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.onPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          AppFormatters.formatDateFull(date),
                          style: theme.textTheme.titleSmall,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ...List.generate(activities.length, (actIndex) {
                    final activity = activities[actIndex];
                    return ActivityTimelineTile(
                      activity: activity,
                      isLastInDay: actIndex == activities.length - 1,
                      onEdit: () => _openActivityForm(trip, existing: activity),
                      onDelete: () => _confirmDeleteActivity(activity),
                      onViewMap: activity.hasCoordinates
                          ? () => _openMap(
                                trip,
                                provider.activities,
                                focus: activity,
                              )
                          : null,
                    );
                  }),
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _buildBudgetTab(Trip trip, TripProvider provider) {
    final summary = provider.selectedBudgetSummary!;
    final subtotals = provider.categorySubtotals;
    final expenses = provider.expenses;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final semantic = AppSemanticColors.of(context);
    final participantNames = provider.participants.map((p) => p.name).toList();

    final sortedSubtotals = subtotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final segmentColors = [
      colors.primary,
      semantic.chartSlate,
      semantic.chartAmber,
      colors.primary.withValues(alpha: 0.65),
      semantic.chartSlate.withValues(alpha: 0.65),
      semantic.chartAmber.withValues(alpha: 0.65),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
      children: [
        BudgetSummaryCard(
          summary: summary,
          participantNames: participantNames,
        ),
        if (sortedSubtotals.isNotEmpty && summary.totalExpense > 0) ...[
          const SizedBox(height: 12),
          // 100% Stacked Category Proportion Card bertajuk temuan utama.
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Pengeluaran terbesar: ${sortedSubtotals.first.key} '
                    '(${((sortedSubtotals.first.value / summary.totalExpense) * 100).round()}%)',
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      height: 12,
                      color: colors.surfaceContainerLow,
                      child: Row(
                        children: List.generate(sortedSubtotals.length, (i) {
                          final val = sortedSubtotals[i].value;
                          final flex =
                              ((val / summary.totalExpense) * 1000).round().clamp(1, 1000);
                          return Expanded(
                            flex: flex,
                            child: Container(
                              margin: EdgeInsets.only(
                                right: i < sortedSubtotals.length - 1 ? 3 : 0,
                              ),
                              decoration: BoxDecoration(
                                color: segmentColors[i % segmentColors.length],
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ...List.generate(sortedSubtotals.length, (i) {
                    final entry = sortedSubtotals[i];
                    final pct =
                        ((entry.value / summary.totalExpense) * 100).round();
                    return Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 6,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: segmentColors[i % segmentColors.length],
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              entry.key,
                              style: theme.textTheme.bodyMedium,
                            ),
                          ),
                          SizedBox(
                            width: 44,
                            child: Text(
                              '$pct%',
                              textAlign: TextAlign.right,
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.w600,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          SizedBox(
                            width: 96,
                            child: Text(
                              AppFormatters.formatRupiah(entry.value),
                              textAlign: TextAlign.right,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: colors.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Total ${sortedSubtotals.length} kategori',
                            style: theme.textTheme.titleSmall,
                          ),
                        ),
                        SizedBox(
                          width: 44,
                          child: Text(
                            '100%',
                            textAlign: TextAlign.right,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 96,
                          child: Text(
                            AppFormatters.formatRupiah(summary.totalExpense),
                            textAlign: TextAlign.right,
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: colors.primary,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 18),
        Text('Riwayat Pengeluaran', style: theme.textTheme.titleMedium),
        const SizedBox(height: 10),
        if (expenses.isEmpty)
          EmptyStateView(
            icon: Icons.receipt_long_outlined,
            title: 'Belum ada catatan pengeluaran',
            description:
                'Catat setiap biaya berdasarkan kategori agar sisa anggaran '
                'dan biaya per peserta terhitung otomatis.',
            actionLabel: 'Catat Pengeluaran',
            onAction: () => _openExpenseForm(trip.id!),
          )
        else
          ...expenses.map((expense) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 6, 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: semantic.oceanTint,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          _categoryIcon(expense.category),
                          size: 20,
                          color: colors.primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              expense.category,
                              style: theme.textTheme.titleSmall,
                            ),
                            if (expense.note != null &&
                                expense.note!.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                expense.note!,
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                            const SizedBox(height: 4),
                            Text(
                              AppFormatters.formatRupiah(expense.amount),
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: colors.primary,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Ubah pengeluaran ${expense.category}',
                        onPressed: () =>
                            _openExpenseForm(trip.id!, existing: expense),
                        icon: Icon(
                          Icons.edit_outlined,
                          size: 20,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Hapus pengeluaran ${expense.category}',
                        onPressed: () => _confirmDeleteExpense(expense),
                        icon: Icon(
                          Icons.delete_outline,
                          size: 20,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _buildChecklistTab(Trip trip, TripProvider provider) {
    final items = provider.checklistItems;
    final doneCount = provider.checklistDoneCount;
    final progress = provider.checklistProgress;
    final pctLabel = '${(progress * 100).round()}%';
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final semantic = AppSemanticColors.of(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      children: [
        // Packing Readiness Card dengan Donut Ring Gauge
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: semantic.oceanTint,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              DonutRingGauge(
                size: 64,
                progress: progress,
                label: pctLabel,
                arcColor: colors.primary,
                trackColor: colors.surface,
                centerBgColor: semantic.oceanTint,
                textColor: colors.primary,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$doneCount dari ${items.length} barang siap',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Daftar perlengkapan tersimpan offline di perangkat ini.',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        // Satu-satunya kontrol tambah barang (Quick Add inline 48px)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextField(
                controller: _quickChecklistController,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'Tambah barang bawaan',
                  hintText: 'Contoh: Jas hujan lipat',
                ),
                onSubmitted: (_) => _submitQuickChecklist(trip.id!),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              height: 48,
              child: FilledButton(
                onPressed: () => _submitQuickChecklist(trip.id!),
                child: const Text('Tambah'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (items.isEmpty)
          EmptyStateView(
            icon: Icons.checklist_outlined,
            title: 'Checklist barang masih kosong',
            description:
                'Catat perlengkapan khusus untuk "${trip.destination}" '
                'melalui kolom di atas agar tidak ada barang yang tertinggal.',
          )
        else
          ...items.map((item) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 6,
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 44,
                        height: 44,
                        child: Center(
                          child: Checkbox(
                            value: item.isChecked,
                            onChanged: (_) =>
                                provider.toggleChecklistItem(item),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: () => provider.toggleChecklistItem(item),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 8,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.itemName,
                                  style: theme.textTheme.bodyLarge?.copyWith(
                                    fontWeight: item.isChecked
                                        ? FontWeight.w400
                                        : FontWeight.w600,
                                    decoration: item.isChecked
                                        ? TextDecoration.lineThrough
                                        : null,
                                    color: item.isChecked
                                        ? colors.onSurfaceVariant
                                        : colors.onSurface,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  item.isChecked
                                      ? 'Sudah masuk tas'
                                      : 'Belum disiapkan',
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Ubah nama ${item.itemName}',
                        onPressed: () => _showChecklistItemDialog(
                          tripId: trip.id!,
                          existing: item,
                        ),
                        icon: Icon(
                          Icons.edit_outlined,
                          size: 20,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Hapus ${item.itemName}',
                        onPressed: () => provider.deleteChecklistItem(
                          item.id!,
                          item.tripId,
                        ),
                        icon: Icon(
                          Icons.delete_outline,
                          size: 20,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }

  IconData _categoryIcon(String category) {
    switch (category) {
      case ExpenseCategories.transportasi:
        return Icons.directions_car_outlined;
      case ExpenseCategories.akomodasi:
        return Icons.hotel_outlined;
      case ExpenseCategories.konsumsi:
        return Icons.restaurant_outlined;
      case ExpenseCategories.tiketWisata:
        return Icons.confirmation_number_outlined;
      case ExpenseCategories.belanja:
        return Icons.shopping_bag_outlined;
      default:
        return Icons.receipt_long_outlined;
    }
  }
}

class _DayPill extends StatelessWidget {
  final String topLabel;
  final String bottomLabel;
  final bool isActive;
  final VoidCallback onTap;

  const _DayPill({
    required this.topLabel,
    required this.bottomLabel,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Material(
      color: isActive ? colors.primary : colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isActive ? colors.primary : colors.outlineVariant,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minWidth: 88, minHeight: 52),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                topLabel,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: isActive ? colors.onPrimary : colors.onSurfaceVariant,
                  fontWeight: FontWeight.w400,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                bottomLabel,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: isActive ? colors.onPrimary : colors.onSurface,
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
