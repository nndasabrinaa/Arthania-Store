import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class ArthaniaColors {
  ArthaniaColors._();

  // Palet rujukan soft pastel pink, kawaii & soft coquette
  static const Color berry = Color(0xFFB65A7A);
  static const Color rose = Color(0xFFE0869D);
  static const Color pastelPink = Color(0xFFF5B4C6);
  static const Color blush = Color(0xFFFADDE6);
  static const Color dustyRose = Color(0xFFDCA6B2);

  // Pendukung kontras & kenyamanan baca
  static const Color cream = Color(0xFFFFF9FB);
  static const Color softWhite = Color(0xFFFFFCFD);
  static const Color cocoa = Color(0xFF5D3A46);
  static const Color cocoaMuted = Color(0xFF8C6672);
  static const Color whatsappGreen = Color(0xFF25B865);
  static const Color warningAmber = Color(0xFFD9822B);
  static const Color successMint = Color(0xFF3FA67C);
  static const Color dangerRose = Color(0xFFC94A6A);
  static const Color infoBlue = Color(0xFF5B8EC9);
}

/// Sistem tipografi Arthania's Store (mengacu visual `image_bf3b96.webp`).
///
/// - Display / judul toko: `Fredoka` (rounded/chubby playful)
/// - Body / label / form / angka: `Nunito` (rounded bersih & empuk)
/// - Script accent (opsional): `Pacifico` (script manis lembut)
///
/// Aman di Flutter Web offline/terblokir: `GoogleFonts.config.allowRuntimeFetching`
/// dimatikan dan tidak memanggil fetch runtime ke `fonts.gstatic.com`.
/// Jika file `.ttf` lokal belum ada di `assets/fonts/`, otomatis memakai
/// `fontFamilyFallback` sistem rounded yang bersih.
class ArthaniaTypography {
  ArthaniaTypography._();

  static const String displayFamily = 'Fredoka';
  static const String bodyFamily = 'Nunito';
  static const String scriptFamily = 'Pacifico';

  static const List<String> roundedFallback = [
    'Fredoka',
    'Nunito',
    'Quicksand',
    'Varela Round',
    'SF Pro Rounded',
    'Hiragino Maru Gothic ProN',
    'Segoe UI Rounded',
    'Segoe UI',
    'Roboto',
    'sans-serif',
  ];

  static const List<String> scriptFallback = [
    'Pacifico',
    'Brush Script MT',
    'Segoe Script',
    'cursive',
    'Fredoka',
    'sans-serif',
  ];

  static TextStyle display({
    double fontSize = 20,
    FontWeight fontWeight = FontWeight.w700,
    Color color = ArthaniaColors.berry,
    double? height,
    double letterSpacing = 0.2,
  }) {
    return TextStyle(
      fontFamily: displayFamily,
      fontFamilyFallback: roundedFallback,
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
    );
  }

  static TextStyle script({
    double fontSize = 22,
    Color color = ArthaniaColors.berry,
    double? height,
  }) {
    return TextStyle(
      fontFamily: scriptFamily,
      fontFamilyFallback: scriptFallback,
      fontSize: fontSize,
      fontWeight: FontWeight.w400,
      color: color,
      height: height,
    );
  }

  static TextStyle body({
    double fontSize = 13.5,
    FontWeight fontWeight = FontWeight.w600,
    Color color = ArthaniaColors.cocoa,
    double? height,
    List<FontFeature>? fontFeatures,
  }) {
    return TextStyle(
      fontFamily: bodyFamily,
      fontFamilyFallback: roundedFallback,
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
      fontFeatures: fontFeatures,
    );
  }

  /// Angka sejajar (`tabularFigures`) untuk harga, stok, kode order, dan KPI.
  static TextStyle tabular({
    double fontSize = 14,
    FontWeight fontWeight = FontWeight.w800,
    Color color = ArthaniaColors.berry,
    double? height,
  }) {
    return TextStyle(
      fontFamily: bodyFamily,
      fontFamilyFallback: roundedFallback,
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }
}

class ArthaniaTheme {
  ArthaniaTheme._();

  static ThemeData build() {
    // Pastikan Flutter Web tidak memicu `TypeError: Failed to fetch`
    // ke fonts.gstatic.com saat offline atau jaringan diblokir.
    GoogleFonts.config.allowRuntimeFetching = false;

    final colorScheme = ColorScheme.fromSeed(
      seedColor: ArthaniaColors.berry,
      primary: ArthaniaColors.berry,
      secondary: ArthaniaColors.rose,
      surface: ArthaniaColors.softWhite,
      onPrimary: Colors.white,
      onSecondary: Colors.white,
      onSurface: ArthaniaColors.cocoa,
    );

    const baseTextTheme = TextTheme(
      displayLarge: TextStyle(
        fontFamily: ArthaniaTypography.displayFamily,
        fontFamilyFallback: ArthaniaTypography.roundedFallback,
        fontWeight: FontWeight.w700,
      ),
      displayMedium: TextStyle(
        fontFamily: ArthaniaTypography.displayFamily,
        fontFamilyFallback: ArthaniaTypography.roundedFallback,
        fontWeight: FontWeight.w700,
      ),
      headlineMedium: TextStyle(
        fontFamily: ArthaniaTypography.displayFamily,
        fontFamilyFallback: ArthaniaTypography.roundedFallback,
        fontWeight: FontWeight.w700,
      ),
      titleLarge: TextStyle(
        fontFamily: ArthaniaTypography.displayFamily,
        fontFamilyFallback: ArthaniaTypography.roundedFallback,
        fontWeight: FontWeight.w600,
      ),
      titleMedium: TextStyle(
        fontFamily: ArthaniaTypography.bodyFamily,
        fontFamilyFallback: ArthaniaTypography.roundedFallback,
        fontWeight: FontWeight.w700,
      ),
      titleSmall: TextStyle(
        fontFamily: ArthaniaTypography.bodyFamily,
        fontFamilyFallback: ArthaniaTypography.roundedFallback,
        fontWeight: FontWeight.w700,
      ),
      bodyLarge: TextStyle(
        fontFamily: ArthaniaTypography.bodyFamily,
        fontFamilyFallback: ArthaniaTypography.roundedFallback,
        fontWeight: FontWeight.w600,
      ),
      bodyMedium: TextStyle(
        fontFamily: ArthaniaTypography.bodyFamily,
        fontFamilyFallback: ArthaniaTypography.roundedFallback,
        fontWeight: FontWeight.w500,
      ),
      bodySmall: TextStyle(
        fontFamily: ArthaniaTypography.bodyFamily,
        fontFamilyFallback: ArthaniaTypography.roundedFallback,
        fontWeight: FontWeight.w500,
      ),
      labelLarge: TextStyle(
        fontFamily: ArthaniaTypography.bodyFamily,
        fontFamilyFallback: ArthaniaTypography.roundedFallback,
        fontWeight: FontWeight.w700,
      ),
      labelMedium: TextStyle(
        fontFamily: ArthaniaTypography.bodyFamily,
        fontFamilyFallback: ArthaniaTypography.roundedFallback,
        fontWeight: FontWeight.w700,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      fontFamily: ArthaniaTypography.bodyFamily,
      fontFamilyFallback: ArthaniaTypography.roundedFallback,
      scaffoldBackgroundColor: ArthaniaColors.blush,
      textTheme: baseTextTheme.apply(
        bodyColor: ArthaniaColors.cocoa,
        displayColor: ArthaniaColors.berry,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: ArthaniaColors.softWhite,
        foregroundColor: ArthaniaColors.berry,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: ArthaniaTypography.display(
          color: ArthaniaColors.berry,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        hintStyle: ArthaniaTypography.body(
          color: ArthaniaColors.cocoaMuted.withValues(alpha: 0.72),
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
        ),
        labelStyle: ArthaniaTypography.body(
          color: ArthaniaColors.cocoaMuted,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: ArthaniaColors.dustyRose),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: ArthaniaColors.pastelPink,
            width: 1.2,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: ArthaniaColors.berry,
            width: 1.5,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: ArthaniaColors.dangerRose),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: ArthaniaColors.berry,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: ArthaniaTypography.body(
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ArthaniaColors.berry,
          side: const BorderSide(color: ArthaniaColors.pastelPink, width: 1.3),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: ArthaniaTypography.body(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: ArthaniaColors.berry,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: ArthaniaColors.berry,
          textStyle: ArthaniaTypography.body(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: ArthaniaColors.berry,
          ),
        ),
      ),
      cardTheme: CardThemeData(
        color: ArthaniaColors.softWhite,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: ArthaniaColors.pastelPink, width: 1.1),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: ArthaniaColors.berry,
        behavior: SnackBarBehavior.floating,
        contentTextStyle: ArthaniaTypography.body(
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }
}
