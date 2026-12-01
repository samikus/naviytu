import 'package:material_ui/material_ui.dart';

/// Apple SF Pro tipografisi ve sakin nötr mimari renk paleti üzerine kurulu uygulama teması.
class AppTheme {
  AppTheme._();

  // Apple sistem fontu (iOS/macOS üzerinde doğrudan SF Pro çözümlenir)
  static const String fontFamily = '.SF Pro Text';
  static const String displayFontFamily = '.SF Pro Display';
  static const List<String> fontFallback = <String>[
    'SF Pro Text',
    'SF Pro Display',
    '-apple-system',
    'Helvetica Neue',
    'Roboto',
  ];

  // Nötr yüzey ve metin rampası (Apple cool stone)
  static const Color canvasBg = Color(0xFFF5F5F7);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFF2F2F7);
  static const Color hairline = Color(0xFFE5E5EA);
  static const Color borderStrong = Color(0xFFD1D1D6);

  // Üç metin rolü
  static const Color inkPrimary = Color(0xFF1D1D1F);
  static const Color inkSecondary = Color(0xFF6E6E73);
  static const Color inkMuted = Color(0xFF8E8E93);

  // Tek baskın vurgu rengi (>= 4.5:1 kontrast)
  static const Color accent = Color(0xFF0066CC);
  static const Color accentSoft = Color(0xFFEBF3FC);

  // Yalnızca anlamsal durum renkleri
  static const Color startGreen = Color(0xFF1E8E3E);
  static const Color destinationRed = Color(0xFFD93025);
  static const Color transitionAmber = Color(0xFFB25E09);

  static const List<FontFeature> tabularNums = <FontFeature>[
    FontFeature.tabularFigures(),
  ];

  static ThemeData get lightTheme {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: accent,
      brightness: Brightness.light,
      primary: accent,
      onPrimary: Colors.white,
      surface: surface,
      onSurface: inkPrimary,
    );

    const baseTextTheme = TextTheme(
      titleLarge: TextStyle(
        fontFamily: displayFontFamily,
        fontFamilyFallback: fontFallback,
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: inkPrimary,
        letterSpacing: -0.3,
        height: 1.25,
      ),
      titleMedium: TextStyle(
        fontFamily: displayFontFamily,
        fontFamilyFallback: fontFallback,
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: inkPrimary,
        letterSpacing: -0.2,
        height: 1.3,
      ),
      bodyLarge: TextStyle(
        fontFamily: fontFamily,
        fontFamilyFallback: fontFallback,
        fontSize: 15,
        fontWeight: FontWeight.w400,
        color: inkPrimary,
        height: 1.35,
      ),
      bodyMedium: TextStyle(
        fontFamily: fontFamily,
        fontFamilyFallback: fontFallback,
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: inkSecondary,
        height: 1.35,
      ),
      labelLarge: TextStyle(
        fontFamily: fontFamily,
        fontFamilyFallback: fontFallback,
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: inkPrimary,
      ),
      labelMedium: TextStyle(
        fontFamily: fontFamily,
        fontFamilyFallback: fontFallback,
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: inkSecondary,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: fontFamily,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: canvasBg,
      textTheme: baseTextTheme,
      dividerColor: hairline,
      appBarTheme: const AppBarTheme(
        backgroundColor: surface,
        foregroundColor: inkPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: displayFontFamily,
          fontFamilyFallback: fontFallback,
          fontSize: 17,
          fontWeight: FontWeight.w600,
          color: inkPrimary,
          letterSpacing: -0.25,
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: hairline, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceMuted,
        hintStyle: const TextStyle(
          fontFamily: fontFamily,
          fontFamilyFallback: fontFallback,
          fontSize: 14,
          fontWeight: FontWeight.w400,
          color: inkMuted,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: accent, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
      ),
    );
  }
}
