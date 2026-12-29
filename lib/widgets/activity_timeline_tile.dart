import 'package:material_ui/material_ui.dart';

import '../models/activity.dart';
import '../services/formatters.dart';
import '../theme/app_theme.dart';

class ActivityTimelineTile extends StatelessWidget {
  final Activity activity;
  final bool isLastInDay;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback? onViewMap;

  const ActivityTimelineTile({
    super.key,
    required this.activity,
    required this.isLastInDay,
    required this.onEdit,
    required this.onDelete,
    this.onViewMap,
  });

  (IconData, bool) _activityVisualMeta() {
    final lower = '${activity.title} ${activity.location ?? ''}'.toLowerCase();
    if (lower.contains('makan') ||
        lower.contains('kuliner') ||
        lower.contains('kopi') ||
        lower.contains('sarapan') ||
        lower.contains('bebek') ||
        lower.contains('restoran')) {
      return (Icons.restaurant_outlined, false);
    }
    if (lower.contains('hotel') ||
        lower.contains('villa') ||
        lower.contains('check-in') ||
        lower.contains('check in')) {
      return (Icons.hotel_outlined, false);
    }
    if (activity.hasCoordinates) {
      return (Icons.location_on_outlined, true);
    }
    return (Icons.explore_outlined, true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final semantic = AppSemanticColors.of(context);
    final (iconData, isPrimaryTint) = _activityVisualMeta();

    return Padding(
      padding: EdgeInsets.only(bottom: isLastInDay ? 0 : 12),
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
                  color: isPrimaryTint
                      ? semantic.oceanTint
                      : colors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  iconData,
                  size: 20,
                  color: isPrimaryTint ? colors.primary : colors.onSurface,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${AppFormatters.formatTimeDot(activity.startTime)}'
                      ' - ${AppFormatters.formatTimeDot(activity.endTime)}',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: colors.primary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      activity.title,
                      style: theme.textTheme.titleMedium,
                    ),
                    if ((activity.location != null &&
                            activity.location!.isNotEmpty) ||
                        (activity.hasCoordinates && onViewMap != null)) ...[
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 10,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (activity.location != null &&
                              activity.location!.isNotEmpty)
                            Text(
                              activity.location!,
                              style: theme.textTheme.bodySmall,
                            ),
                          if (activity.hasCoordinates && onViewMap != null)
                            InkWell(
                              onTap: onViewMap,
                              borderRadius: BorderRadius.circular(6),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 2,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.location_on_outlined,
                                      size: 14,
                                      color: colors.primary,
                                    ),
                                    const SizedBox(width: 2),
                                    Text(
                                      'Peta',
                                      style: theme.textTheme.labelMedium
                                          ?.copyWith(color: colors.primary),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Ubah kegiatan ${activity.title}',
                icon: Icon(
                  Icons.edit_outlined,
                  size: 20,
                  color: colors.onSurfaceVariant,
                ),
                onPressed: onEdit,
              ),
              IconButton(
                tooltip: 'Hapus kegiatan ${activity.title}',
                icon: Icon(
                  Icons.delete_outline,
                  size: 20,
                  color: colors.onSurfaceVariant,
                ),
                onPressed: onDelete,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
