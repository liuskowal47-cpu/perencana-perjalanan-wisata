import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

class DonutRingGauge extends StatelessWidget {
  final double size;
  final double progress;
  final String label;
  final Color arcColor;
  final Color trackColor;
  final Color centerBgColor;
  final Color textColor;

  const DonutRingGauge({
    super.key,
    this.size = 76,
    required this.progress,
    required this.label,
    required this.arcColor,
    required this.trackColor,
    required this.centerBgColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    final strokeWidth = (size * 0.14).clamp(6.0, 12.0);
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size.square(size),
            painter: _DonutRingPainter(
              progress: progress.clamp(0.0, 1.0),
              strokeWidth: strokeWidth,
              arcColor: arcColor,
              trackColor: trackColor,
              centerBgColor: centerBgColor,
            ),
          ),
          Padding(
            padding: EdgeInsets.all(strokeWidth + 2),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: TextStyle(
                  fontFamily: AppTheme.headingFont,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: textColor,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DonutRingPainter extends CustomPainter {
  final double progress;
  final double strokeWidth;
  final Color arcColor;
  final Color trackColor;
  final Color centerBgColor;

  const _DonutRingPainter({
    required this.progress,
    required this.strokeWidth,
    required this.arcColor,
    required this.trackColor,
    required this.centerBgColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;

    canvas.drawCircle(
      center,
      radius - strokeWidth / 2,
      Paint()..color = centerBgColor,
    );

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress > 0) {
      final arcPaint = Paint()
        ..color = arcColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = progress >= 0.995 ? StrokeCap.butt : StrokeCap.round;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        arcPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DonutRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.arcColor != arcColor ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.centerBgColor != centerBgColor;
  }
}

class ParticipantAvatarRow extends StatelessWidget {
  final List<String> names;
  final int totalCount;
  final String? trailingLabel;

  const ParticipantAvatarRow({
    super.key,
    required this.names,
    required this.totalCount,
    this.trailingLabel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final semantic = AppSemanticColors.of(context);

    final palette = [
      (colors.primary, colors.onPrimary),
      (semantic.chartSlate, semantic.chartOnSlate),
      (semantic.chartAmber, colors.onSecondary),
    ];

    final initials = names.isNotEmpty
        ? names.take(3).map((n) {
            final clean = n.trim();
            return clean.isEmpty ? '?' : clean.substring(0, 1).toUpperCase();
          }).toList()
        : List.generate(
            totalCount.clamp(1, 3),
            (i) => String.fromCharCode(65 + i),
          );

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < initials.length; i++) ...[
          Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: palette[i % palette.length].$1,
              shape: BoxShape.circle,
            ),
            child: Text(
              initials[i],
              style: TextStyle(
                fontFamily: AppTheme.headingFont,
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: palette[i % palette.length].$2,
              ),
            ),
          ),
          const SizedBox(width: 4),
        ],
        if (trailingLabel != null && trailingLabel!.isNotEmpty)
          Flexible(
            child: Text(
              trailingLabel!,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
    );
  }
}
