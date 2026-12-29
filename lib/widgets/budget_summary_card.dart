import 'package:material_ui/material_ui.dart';

import '../services/formatters.dart';
import '../services/trip_calculator.dart';
import '../theme/app_theme.dart';
import 'donut_ring_gauge.dart';

class BudgetSummaryCard extends StatelessWidget {
  final BudgetSummary summary;
  final List<String> participantNames;

  const BudgetSummaryCard({
    super.key,
    required this.summary,
    this.participantNames = const [],
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final semantic = AppSemanticColors.of(context);
    final thresholdPercent =
        (TripCalculator.budgetWarningThreshold * 100).round();

    const tabularStyle = [FontFeature.tabularFigures()];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Midnight Harbor Hero Budget Card dengan Donut Ring Gauge
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: semantic.heroBg,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          summary.isOverBudget
                              ? 'Melebihi anggaran'
                              : 'Sisa anggaran',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: summary.isOverBudget
                                ? semantic.heroCoral
                                : semantic.heroMuted,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          AppFormatters.formatRupiah(summary.remainingBudget),
                          style: theme.textTheme.headlineMedium?.copyWith(
                            color: summary.isOverBudget
                                ? semantic.heroCoral
                                : semantic.heroInk,
                            fontFeatures: tabularStyle,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${AppFormatters.formatRupiah(summary.totalExpense)}'
                          ' / ${AppFormatters.formatRupiah(summary.totalBudget)}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: semantic.heroMuted,
                            fontFeatures: tabularStyle,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  DonutRingGauge(
                    size: 76,
                    progress: (summary.usagePercentage / 100.0).clamp(0.0, 1.0),
                    label: AppFormatters.formatPercentage(
                      summary.usagePercentage,
                    ),
                    arcColor: summary.isWarning
                        ? semantic.heroCoral
                        : AppColors.darkPrimary,
                    trackColor: semantic.heroTrack,
                    centerBgColor: semantic.heroBg,
                    textColor: summary.isOverBudget
                        ? semantic.heroCoral
                        : semantic.heroInk,
                  ),
                ],
              ),
              if (summary.isWarning) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: semantic.heroWarnStrip,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        color: semantic.heroCoral,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          summary.isOverBudget
                              ? 'Anggaran terlampaui (defisit '
                                  '${AppFormatters.formatRupiah(summary.remainingBudget.abs())})'
                              : 'Peringatan >$thresholdPercent%: '
                                  '${AppFormatters.formatPercentage(summary.usagePercentage)} terpakai, '
                                  'sisa ${AppFormatters.formatRupiah(summary.remainingBudget)}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: semantic.heroCoral,
                            fontWeight: FontWeight.w600,
                            fontFeatures: tabularStyle,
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
        const SizedBox(height: 12),
        // Kartu Pembagian Biaya per Peserta (Split Bill)
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Biaya per peserta (${summary.participantCount} orang)',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        AppFormatters.formatRupiah(summary.costPerParticipant),
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: colors.primary,
                          fontFeatures: tabularStyle,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Dibulatkan ke atas kelipatan '
                        '${AppFormatters.formatRupiah(TripCalculator.costPerParticipantRoundingUnit)}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                ParticipantAvatarRow(
                  names: participantNames,
                  totalCount: summary.participantCount,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
