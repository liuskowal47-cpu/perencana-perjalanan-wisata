import 'package:material_ui/material_ui.dart';

import '../services/database_helper.dart';
import '../services/formatters.dart';
import '../services/trip_calculator.dart';
import '../theme/app_theme.dart';
import 'donut_ring_gauge.dart';
import 'scenic_destination_cover.dart';

class TripCard extends StatelessWidget {
  final TripOverview overview;
  final int index;
  final bool featured;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const TripCard({
    super.key,
    required this.overview,
    this.index = 0,
    this.featured = false,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final trip = overview.trip;
    final usagePercent = TripCalculator.calculateBudgetUsagePercentage(
      overview.totalExpense,
      trip.budget,
    );
    final isWarning = TripCalculator.isBudgetWarningExceeded(
      overview.totalExpense,
      trip.budget,
    );
    final remaining = trip.budget - overview.totalExpense;
    final isOverBudget = remaining < 0;
    final thresholdPercent =
        (TripCalculator.budgetWarningThreshold * 100).round();

    final dateAndDays =
        '${AppFormatters.formatDateRange(trip.startDate, trip.endDate)}'
        ' · ${trip.totalDays} hari'
        ' · ${overview.activityCount} kegiatan';

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Stack(
              children: [
                ScenicDestinationCover(
                  title: trip.destination,
                  subtitle: dateAndDays,
                  variant: pickScenicVariant(
                    trip.destination,
                    indexHint: index,
                  ),
                  minHeight: featured || isWarning ? 136 : 104,
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: Material(
                    color: const Color(0xB80F172A),
                    shape: const CircleBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: PopupMenuButton<String>(
                      tooltip: 'Opsi perjalanan ${trip.destination}',
                      icon: const Icon(
                        Icons.more_horiz,
                        color: AppColors.heroInk,
                        size: 20,
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 44,
                        minHeight: 44,
                      ),
                      onSelected: (value) {
                        if (value == 'edit') {
                          onEdit();
                        } else if (value == 'delete') {
                          onDelete();
                        }
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                          value: 'edit',
                          child: Row(
                            children: [
                              Icon(Icons.edit_outlined, size: 18),
                              SizedBox(width: 10),
                              Text('Ubah Perjalanan'),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              Icon(Icons.delete_outline, size: 18),
                              SizedBox(width: 10),
                              Text('Hapus Perjalanan'),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        ParticipantAvatarRow(
                          names: const [],
                          totalCount: overview.participantCount,
                          trailingLabel:
                              '${overview.participantCount} peserta'
                              ' · ${overview.checklistDone}/${overview.checklistTotal} siap',
                        ),
                        Text(
                          AppFormatters.formatPercentage(usagePercent),
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: isWarning
                                ? colors.onErrorContainer
                                : colors.primary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: (usagePercent / 100.0).clamp(0.0, 1.0),
                      minHeight: 8,
                      backgroundColor: colors.surfaceContainerLow,
                      color: isWarning ? colors.secondary : colors.primary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      alignment: WrapAlignment.spaceBetween,
                      children: [
                        Text(
                          AppFormatters.formatRupiah(overview.totalExpense),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurface,
                            fontWeight: FontWeight.w600,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        Text(
                          'Anggaran ${AppFormatters.formatRupiah(trip.budget)}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isWarning) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: colors.errorContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.warning_amber_rounded,
                            size: 18,
                            color: colors.onErrorContainer,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              isOverBudget
                                  ? 'Defisit anggaran sebesar '
                                      '${AppFormatters.formatRupiah(remaining.abs())}'
                                  : 'Anggaran melewati batas $thresholdPercent%, '
                                      'sisa ${AppFormatters.formatRupiah(remaining)}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.onErrorContainer,
                                fontWeight: FontWeight.w600,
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
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
