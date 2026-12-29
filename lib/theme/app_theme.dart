import 'package:material_ui/material_ui.dart';

class AppColors {
  // Palet Warm Sunlit Coastal (terverifikasi contrast-check.py >= 5.04:1 di Light & Dark).
  static const Color lightBg = Color(0xFFF7F5F0);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightTint = Color(0xFFEDE9E0);
  static const Color lightOceanTint = Color(0xFFE6F3F6);
  static const Color lightPrimary = Color(0xFF0B6B82);
  static const Color lightOnPrimary = Color(0xFFFFFFFF);
  static const Color lightAlert = Color(0xFFB83B0A);
  static const Color lightOnAlert = Color(0xFFFFFFFF);
  static const Color lightInk = Color(0xFF121E28);
  static const Color lightMuted = Color(0xFF4E5D6C);
  static const Color lightOutline = Color(0xFF6B7884);
  static const Color lightDivider = Color(0xFFDDD7CC);
  static const Color lightWarnBg = Color(0xFFFDF0E8);
  static const Color lightWarnInk = Color(0xFF962D07);
  static const Color lightChartSlate = Color(0xFF334155);
  static const Color lightChartOnSlate = Color(0xFFFFFFFF);
  static const Color lightChartAmber = Color(0xFF8A5003);

  static const Color darkBg = Color(0xFF0C141C);
  static const Color darkCard = Color(0xFF14202C);
  static const Color darkTint = Color(0xFF1E2E3D);
  static const Color darkOceanTint = Color(0xFF122D3C);
  static const Color darkPrimary = Color(0xFF38BDF8);
  static const Color darkOnPrimary = Color(0xFF062436);
  static const Color darkAlert = Color(0xFFFB923C);
  static const Color darkOnAlert = Color(0xFF260D02);
  static const Color darkInk = Color(0xFFF2F5F8);
  static const Color darkMuted = Color(0xFFB4C4D4);
  static const Color darkOutline = Color(0xFF6E8296);
  static const Color darkDivider = Color(0xFF263747);
  static const Color darkWarnBg = Color(0xFF2C160D);
  static const Color darkWarnInk = Color(0xFFFDBA74);
  static const Color darkChartSlate = Color(0xFF94A3B8);
  static const Color darkChartOnSlate = Color(0xFF0C141C);
  static const Color darkChartAmber = Color(0xFFFBBF24);

  // Midnight Harbor Hero Surface (konsisten di Mode Terang & Gelap).
  static const Color heroBg = Color(0xFF102836);
  static const Color heroInk = Color(0xFFFFFFFF);
  static const Color heroMuted = Color(0xFFDCE8F0);
  static const Color heroCoral = Color(0xFFFDBA74);
  static const Color heroTrack = Color(0xFF1F3E50);
  static const Color heroWarnStrip = Color(0xFF2D201B);
}

class AppSemanticColors extends ThemeExtension<AppSemanticColors> {
  final Color oceanTint;
  final Color chartSlate;
  final Color chartOnSlate;
  final Color chartAmber;
  final Color heroBg;
  final Color heroInk;
  final Color heroMuted;
  final Color heroCoral;
  final Color heroTrack;
  final Color heroWarnStrip;

  const AppSemanticColors({
    required this.oceanTint,
    required this.chartSlate,
    required this.chartOnSlate,
    required this.chartAmber,
    required this.heroBg,
    required this.heroInk,
    required this.heroMuted,
    required this.heroCoral,
    required this.heroTrack,
    required this.heroWarnStrip,
  });

  static AppSemanticColors of(BuildContext context) {
    final ext = Theme.of(context).extension<AppSemanticColors>();
    if (ext != null) return ext;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? dark : light;
  }

  static const AppSemanticColors light = AppSemanticColors(
    oceanTint: AppColors.lightOceanTint,
    chartSlate: AppColors.lightChartSlate,
    chartOnSlate: AppColors.lightChartOnSlate,
    chartAmber: AppColors.lightChartAmber,
    heroBg: AppColors.heroBg,
    heroInk: AppColors.heroInk,
    heroMuted: AppColors.heroMuted,
    heroCoral: AppColors.heroCoral,
    heroTrack: AppColors.heroTrack,
    heroWarnStrip: AppColors.heroWarnStrip,
  );

  static const AppSemanticColors dark = AppSemanticColors(
    oceanTint: AppColors.darkOceanTint,
    chartSlate: AppColors.darkChartSlate,
    chartOnSlate: AppColors.darkChartOnSlate,
    chartAmber: AppColors.darkChartAmber,
    heroBg: AppColors.heroBg,
    heroInk: AppColors.heroInk,
    heroMuted: AppColors.heroMuted,
    heroCoral: AppColors.heroCoral,
    heroTrack: AppColors.heroTrack,
    heroWarnStrip: AppColors.heroWarnStrip,
  );

  @override
  AppSemanticColors copyWith({
    Color? oceanTint,
    Color? chartSlate,
    Color? chartOnSlate,
    Color? chartAmber,
    Color? heroBg,
    Color? heroInk,
    Color? heroMuted,
    Color? heroCoral,
    Color? heroTrack,
    Color? heroWarnStrip,
  }) {
    return AppSemanticColors(
      oceanTint: oceanTint ?? this.oceanTint,
      chartSlate: chartSlate ?? this.chartSlate,
      chartOnSlate: chartOnSlate ?? this.chartOnSlate,
      chartAmber: chartAmber ?? this.chartAmber,
      heroBg: heroBg ?? this.heroBg,
      heroInk: heroInk ?? this.heroInk,
      heroMuted: heroMuted ?? this.heroMuted,
      heroCoral: heroCoral ?? this.heroCoral,
      heroTrack: heroTrack ?? this.heroTrack,
      heroWarnStrip: heroWarnStrip ?? this.heroWarnStrip,
    );
  }

  @override
  AppSemanticColors lerp(ThemeExtension<AppSemanticColors>? other, double t) {
    if (other is! AppSemanticColors) return this;
    return AppSemanticColors(
      oceanTint: Color.lerp(oceanTint, other.oceanTint, t) ?? oceanTint,
      chartSlate: Color.lerp(chartSlate, other.chartSlate, t) ?? chartSlate,
      chartOnSlate:
          Color.lerp(chartOnSlate, other.chartOnSlate, t) ?? chartOnSlate,
      chartAmber: Color.lerp(chartAmber, other.chartAmber, t) ?? chartAmber,
      heroBg: Color.lerp(heroBg, other.heroBg, t) ?? heroBg,
      heroInk: Color.lerp(heroInk, other.heroInk, t) ?? heroInk,
      heroMuted: Color.lerp(heroMuted, other.heroMuted, t) ?? heroMuted,
      heroCoral: Color.lerp(heroCoral, other.heroCoral, t) ?? heroCoral,
      heroTrack: Color.lerp(heroTrack, other.heroTrack, t) ?? heroTrack,
      heroWarnStrip:
          Color.lerp(heroWarnStrip, other.heroWarnStrip, t) ?? heroWarnStrip,
    );
  }
}

class AppTheme {
  static const String headingFont = 'Poppins';
  static const String bodyFont = 'OpenSans';

  static ThemeData get light => _buildTheme(isDark: false);
  static ThemeData get dark => _buildTheme(isDark: true);

  static ThemeData _buildTheme({required bool isDark}) {
    final bg = isDark ? AppColors.darkBg : AppColors.lightBg;
    final card = isDark ? AppColors.darkCard : AppColors.lightCard;
    final tint = isDark ? AppColors.darkTint : AppColors.lightTint;
    final primary = isDark ? AppColors.darkPrimary : AppColors.lightPrimary;
    final onPrimary =
        isDark ? AppColors.darkOnPrimary : AppColors.lightOnPrimary;
    final alert = isDark ? AppColors.darkAlert : AppColors.lightAlert;
    final onAlert = isDark ? AppColors.darkOnAlert : AppColors.lightOnAlert;
    final ink = isDark ? AppColors.darkInk : AppColors.lightInk;
    final muted = isDark ? AppColors.darkMuted : AppColors.lightMuted;
    final outline = isDark ? AppColors.darkOutline : AppColors.lightOutline;
    final divider = isDark ? AppColors.darkDivider : AppColors.lightDivider;
    final warnBg = isDark ? AppColors.darkWarnBg : AppColors.lightWarnBg;
    final warnInk = isDark ? AppColors.darkWarnInk : AppColors.lightWarnInk;

    final colorScheme = ColorScheme(
      brightness: isDark ? Brightness.dark : Brightness.light,
      primary: primary,
      onPrimary: onPrimary,
      primaryContainer:
          isDark ? AppColors.darkOceanTint : AppColors.lightOceanTint,
      onPrimaryContainer: ink,
      secondary: alert,
      onSecondary: onAlert,
      secondaryContainer: warnBg,
      onSecondaryContainer: warnInk,
      error: alert,
      onError: onAlert,
      errorContainer: warnBg,
      onErrorContainer: warnInk,
      surface: card,
      onSurface: ink,
      onSurfaceVariant: muted,
      surfaceContainerLowest: bg,
      surfaceContainerLow: tint,
      surfaceContainer: tint,
      outline: outline,
      outlineVariant: divider,
    );

    final baseText = isDark
        ? Typography.material2021().white
        : Typography.material2021().black;

    final textTheme = baseText
        .apply(fontFamily: bodyFont, bodyColor: ink, displayColor: ink)
        .copyWith(
          headlineMedium: baseText.headlineMedium?.copyWith(
            fontFamily: headingFont,
            fontSize: 24,
            fontWeight: FontWeight.w600,
            color: ink,
            height: 1.3,
          ),
          headlineSmall: baseText.headlineSmall?.copyWith(
            fontFamily: headingFont,
            fontSize: 22,
            fontWeight: FontWeight.w600,
            color: ink,
            height: 1.3,
          ),
          titleLarge: baseText.titleLarge?.copyWith(
            fontFamily: headingFont,
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: ink,
            height: 1.35,
          ),
          titleMedium: baseText.titleMedium?.copyWith(
            fontFamily: headingFont,
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: ink,
            height: 1.35,
          ),
          titleSmall: baseText.titleSmall?.copyWith(
            fontFamily: headingFont,
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: ink,
            height: 1.35,
          ),
          bodyLarge: baseText.bodyLarge?.copyWith(
            fontFamily: bodyFont,
            fontSize: 15,
            color: ink,
            height: 1.4,
          ),
          bodyMedium: baseText.bodyMedium?.copyWith(
            fontFamily: bodyFont,
            fontSize: 13,
            color: ink,
            height: 1.4,
          ),
          bodySmall: baseText.bodySmall?.copyWith(
            fontFamily: bodyFont,
            fontSize: 12,
            color: muted,
            height: 1.35,
          ),
          labelLarge: baseText.labelLarge?.copyWith(
            fontFamily: headingFont,
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: ink,
          ),
          labelMedium: baseText.labelMedium?.copyWith(
            fontFamily: bodyFont,
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: muted,
          ),
          labelSmall: baseText.labelSmall?.copyWith(
            fontFamily: bodyFont,
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: muted,
          ),
        );

    return ThemeData(
      useMaterial3: true,
      fontFamily: bodyFont,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: bg,
      textTheme: textTheme,
      dividerColor: divider,
      extensions: [
        isDark ? AppSemanticColors.dark : AppSemanticColors.light,
      ],
      appBarTheme: AppBarTheme(
        backgroundColor: bg,
        foregroundColor: ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
        iconTheme: IconThemeData(color: ink, size: 22),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(44, 44),
          tapTargetSize: MaterialTapTargetSize.padded,
        ),
      ),
      cardTheme: CardThemeData(
        color: card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: divider, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: card,
        labelStyle: TextStyle(
          fontFamily: bodyFont,
          color: muted,
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
        floatingLabelStyle: TextStyle(
          fontFamily: bodyFont,
          color: primary,
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
        hintStyle: TextStyle(fontFamily: bodyFont, color: muted, fontSize: 13),
        errorStyle: TextStyle(
          fontFamily: bodyFont,
          color: warnInk,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
        prefixIconColor: muted,
        suffixIconColor: muted,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: outline, width: 1.2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: divider, width: 1.2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: alert, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: alert, width: 2),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: onPrimary,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontFamily: headingFont,
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primary,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          side: BorderSide(color: divider, width: 1.2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontFamily: headingFont,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primary,
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontFamily: headingFont,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
      // Seluruh aksi utama (termasuk FAB) konsisten memakai Ocean Teal.
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: primary,
        foregroundColor: onPrimary,
        elevation: 3,
        extendedTextStyle: const TextStyle(
          fontFamily: headingFont,
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return primary;
          return Colors.transparent;
        }),
        checkColor: WidgetStatePropertyAll(onPrimary),
        side: BorderSide(color: outline, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: isDark ? AppColors.lightBg : AppColors.heroBg,
        contentTextStyle: TextStyle(
          fontFamily: bodyFont,
          color: isDark ? AppColors.lightInk : AppColors.heroInk,
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: divider),
        ),
      ),
    );
  }
}
