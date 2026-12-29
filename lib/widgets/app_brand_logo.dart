import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

class AppBrandLogo extends StatelessWidget {
  final double size;

  const AppBrandLogo({
    super.key,
    this.size = 40,
  });

  @override
  Widget build(BuildContext context) {
    final radius = size >= 80
        ? 24.0
        : size >= 56
            ? 16.0
            : 12.0;

    return Semantics(
      label: 'Logo Rencana Wisata',
      image: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: SizedBox(
          width: size,
          height: size,
          child: CustomPaint(
            painter: _AppBrandLogoPainter(),
          ),
        ),
      ),
    );
  }
}

class _AppBrandLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Latar squircle Ocean Teal (identitas tetap di Mode Terang & Gelap).
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = AppColors.lightPrimary,
    );

    // Siluet pin rute wisata (putih bersih, proporsi tepat seperti di FigCraft).
    final pinLeft = w * 0.25;
    final pinTop = h * 0.125;
    final pinW = w * 0.50;
    final pinH = h * 0.625;

    final sx = pinW / 44.0;
    final sy = pinH / 54.0;

    final pinPath = Path()
      ..moveTo(pinLeft + 22 * sx, pinTop)
      ..cubicTo(
        pinLeft + 9.85 * sx,
        pinTop,
        pinLeft,
        pinTop + 9.85 * sy,
        pinLeft,
        pinTop + 22 * sy,
      )
      ..cubicTo(
        pinLeft,
        pinTop + 37.5 * sy,
        pinLeft + 22 * sx,
        pinTop + 54 * sy,
        pinLeft + 22 * sx,
        pinTop + 54 * sy,
      )
      ..cubicTo(
        pinLeft + 22 * sx,
        pinTop + 54 * sy,
        pinLeft + 44 * sx,
        pinTop + 37.5 * sy,
        pinLeft + 44 * sx,
        pinTop + 22 * sy,
      )
      ..cubicTo(
        pinLeft + 44 * sx,
        pinTop + 9.85 * sy,
        pinLeft + 34.15 * sx,
        pinTop,
        pinLeft + 22 * sx,
        pinTop,
      )
      ..close();

    canvas.drawPath(pinPath, Paint()..color = AppColors.heroInk);

    // Lensa Midnight Harbor dan inti matahari kompas hangat di tengah pin.
    final lensCenter = Offset(w * 0.50, h * 0.375);
    canvas.drawCircle(
      lensCenter,
      w * 0.135,
      Paint()..color = AppColors.heroBg,
    );
    canvas.drawCircle(
      lensCenter,
      w * 0.082,
      Paint()..color = AppColors.heroCoral,
    );

    // Ombak pesisir halus di bawah ujung pin.
    final waveLeft = w * 0.21;
    final waveTop = h * 0.79;
    final waveW = w * 0.58;
    final waveH = h * 0.085;
    final wx = waveW / 56.0;
    final wy = waveH / 10.0;

    final wavePath = Path()
      ..moveTo(waveLeft, waveTop + 6 * wy)
      ..quadraticBezierTo(
        waveLeft + 14 * wx,
        waveTop,
        waveLeft + 28 * wx,
        waveTop + 5 * wy,
      )
      ..quadraticBezierTo(
        waveLeft + 42 * wx,
        waveTop + 10 * wy,
        waveLeft + 56 * wx,
        waveTop + 3 * wy,
      );

    canvas.drawPath(
      wavePath,
      Paint()
        ..color = AppColors.heroCoral
        ..style = PaintingStyle.stroke
        ..strokeWidth = (w * 0.042).clamp(1.8, 12.0)
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
