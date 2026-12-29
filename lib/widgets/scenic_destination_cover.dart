import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

enum ScenicVariant { coastal, heritage }

ScenicVariant pickScenicVariant(String destination, {int indexHint = 0}) {
  final lower = destination.toLowerCase();
  const heritageKeywords = [
    'jogja',
    'yogyakarta',
    'borobudur',
    'prambanan',
    'candi',
    'bandung',
    'bromo',
    'gunung',
    'malang',
    'solo',
    'semarang',
    'dieng',
    'toraja',
  ];
  for (final keyword in heritageKeywords) {
    if (lower.contains(keyword)) return ScenicVariant.heritage;
  }
  const coastalKeywords = [
    'bali',
    'ubud',
    'penida',
    'pantai',
    'lombok',
    'komodo',
    'bajo',
    'raja ampat',
    'bunaken',
    'belitung',
    'derawan',
  ];
  for (final keyword in coastalKeywords) {
    if (lower.contains(keyword)) return ScenicVariant.coastal;
  }
  return indexHint.isOdd ? ScenicVariant.heritage : ScenicVariant.coastal;
}

class ScenicDestinationCover extends StatelessWidget {
  final String title;
  final String subtitle;
  final ScenicVariant variant;
  final double minHeight;
  final Widget? topBar;
  final BorderRadius? borderRadius;

  const ScenicDestinationCover({
    super.key,
    required this.title,
    required this.subtitle,
    this.variant = ScenicVariant.coastal,
    this.minHeight = 128,
    this.topBar,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final hasTopBar = topBar != null;

    final content = ConstrainedBox(
      constraints: BoxConstraints(minHeight: minHeight),
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _ScenicCoverPainter(
                variant: variant,
                isDark: isDark,
                hasTopActions: hasTopBar,
              ),
            ),
          ),
          // Smooth single-hue bottom scrim menjamin kontras >= 7:1 untuk teks putih.
          Positioned.fill(
            child: DecoratedBox(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment(0, -0.45),
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x000F172A),
                    Color(0xE60F172A),
                  ],
                ),
              ),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (topBar != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                  child: topBar!,
                )
              else
                SizedBox(height: (minHeight - 72).clamp(24.0, 96.0)),
              if (topBar != null) const SizedBox(height: 28),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: AppColors.heroInk,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.heroMuted,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );

    if (borderRadius != null) {
      return ClipRRect(borderRadius: borderRadius!, child: content);
    }
    return ClipRect(child: content);
  }
}

class CoverCircleActionButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  const CoverCircleActionButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: const Color(0xB80F172A),
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(icon, size: 20, color: AppColors.heroInk),
          ),
        ),
      ),
    );
  }
}

class _ScenicCoverPainter extends CustomPainter {
  final ScenicVariant variant;
  final bool isDark;
  final bool hasTopActions;

  const _ScenicCoverPainter({
    required this.variant,
    required this.isDark,
    required this.hasTopActions,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    if (variant == ScenicVariant.coastal) {
      final sky = isDark ? const Color(0xFF0C4A6E) : const Color(0xFF155E75);
      final hillFar =
          isDark ? const Color(0xFF115E59) : const Color(0xFF0F766E);
      final hillNear =
          isDark ? const Color(0xFF064E3B) : const Color(0xFF115E59);
      final ocean =
          isDark ? const Color(0xFF0369A1) : const Color(0xFF0284C7);

      canvas.drawRect(Offset.zero & size, Paint()..color = sky);

      final sunRadius = hasTopActions ? 18.0 : 20.0;
      final sunCenter = hasTopActions
          ? Offset(w * 0.48, (h * 0.44).clamp(58.0, h * 0.56))
          : Offset(w - 66, 34);
      canvas.drawCircle(
        sunCenter,
        sunRadius,
        Paint()..color = AppColors.heroCoral,
      );

      final farPath = Path()
        ..moveTo(0, h * 0.68)
        ..quadraticBezierTo(w * 0.22, h * 0.34, w * 0.46, h * 0.56)
        ..quadraticBezierTo(w * 0.72, h * 0.76, w, h * 0.42)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close();
      canvas.drawPath(farPath, Paint()..color = hillFar);

      final nearPath = Path()
        ..moveTo(0, h * 0.64)
        ..quadraticBezierTo(w * 0.30, h * 0.84, w * 0.60, h * 0.62)
        ..quadraticBezierTo(w * 0.82, h * 0.48, w, h * 0.66)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close();
      canvas.drawPath(nearPath, Paint()..color = hillNear);

      final bayPath = Path()
        ..moveTo(w * 0.34, h)
        ..quadraticBezierTo(w * 0.58, h * 0.68, w, h * 0.74)
        ..lineTo(w, h)
        ..close();
      canvas.drawPath(bayPath, Paint()..color = ocean);
    } else {
      final sky = isDark ? const Color(0xFF7C2D12) : const Color(0xFF9A3412);
      final ridge = isDark ? const Color(0xFF431407) : const Color(0xFF7C2D12);
      final temple = isDark ? const Color(0xFF1C1917) : const Color(0xFF431407);

      canvas.drawRect(Offset.zero & size, Paint()..color = sky);

      final sunCenter = hasTopActions
          ? Offset(w * 0.48, (h * 0.44).clamp(58.0, h * 0.56))
          : Offset(w - 72, 30);
      canvas.drawCircle(sunCenter, 18, Paint()..color = AppColors.heroCoral);

      final ridgePath = Path()
        ..moveTo(0, h * 0.72)
        ..lineTo(w * 0.25, h * 0.42)
        ..lineTo(w * 0.48, h * 0.62)
        ..lineTo(w * 0.76, h * 0.32)
        ..lineTo(w, h * 0.68)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close();
      canvas.drawPath(ridgePath, Paint()..color = ridge);

      final tx = w * 0.54;
      final tw = 116.0;
      final top = h * 0.24;
      final templePath = Path()
        ..moveTo(tx + tw * 0.50, top)
        ..lineTo(tx + tw * 0.56, top + 16)
        ..lineTo(tx + tw * 0.66, top + 16)
        ..lineTo(tx + tw * 0.70, top + 28)
        ..lineTo(tx + tw * 0.82, top + 28)
        ..lineTo(tx + tw * 0.90, top + 44)
        ..lineTo(tx + tw, top + 44)
        ..lineTo(tx + tw, h)
        ..lineTo(tx, h)
        ..lineTo(tx, top + 44)
        ..lineTo(tx + tw * 0.10, top + 44)
        ..lineTo(tx + tw * 0.18, top + 28)
        ..lineTo(tx + tw * 0.30, top + 28)
        ..lineTo(tx + tw * 0.34, top + 16)
        ..lineTo(tx + tw * 0.44, top + 16)
        ..close();
      canvas.drawPath(templePath, Paint()..color = temple);
    }
  }

  @override
  bool shouldRepaint(covariant _ScenicCoverPainter oldDelegate) {
    return oldDelegate.variant != variant ||
        oldDelegate.isDark != isDark ||
        oldDelegate.hasTopActions != hasTopActions;
  }
}
