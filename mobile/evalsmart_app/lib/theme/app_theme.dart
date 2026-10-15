import 'package:flutter/material.dart';

/// Shared Ice Blue palette for all portals. Legacy names remain compatible.
class AppColors {
  static const Color surfaceHighlight = Color(0xFFF3F9FD);
  static const Color surfaceTint = Color(0xFFDEECF6);
  static const Color mauve = Color(0xFFBCDDED);
  static const Color skyAccent = Color(0xFF1683C5);
  // Light navigation surfaces use dark foregrounds in each portal.
  static const Color navigationPrimary = Color(0xFFE5F1F7);
  static const Color background = Color(0xFFD9EAF4);
  static const Color surface = Color(0xFFEDF6FC);
  static const Color surfaceMuted = Color(0xFFE3EFF8);
  static const Color sidebarBg = Color(0xFFE5F1F7);
  static const Color sidebarText = Color(0xFF1E3B50);
  static const Color textDark = Color(0xFF1E3B50);
  static const Color textGray = Color(0xFF4E677A);
  static const Color primaryStart = Color(0xFF006BC7);
  static const Color primaryEnd = Color(0xFF00549F);
  static const Color primarySoft = Color(0xFFD8ECFC);
  static const Color border = Color(0xFFBCD2E2);
  static const Color shadow = Color(0xFF326483);
  static const Color amber = Color(0xFFB7791F);
  static const Color coral = Color(0xFFCA6C60);
  static const Color success = Color(0xFF256144);
  static const Color error = Color(0xFF994637);
  static const Color adminBackground = background;
  static const Color adminSurface = surface;
  static const Color adminSurfaceMuted = surfaceMuted;
  static const Color adminPrimary = primaryStart;
  static const Color adminPrimaryDark = primaryEnd;
  static const Color adminPrimarySoft = primarySoft;
  static const Color adminText = textDark;
  static const Color adminTextMuted = textGray;
  static const Color adminBorder = border;
  static const Color adminSuccess = success;
  static const Color adminSuccessSoft = Color(0xFFEDF6F0);
  static const Color adminWarning = Color(0xFF805518);
  static const Color adminWarningSoft = Color(0xFFFBF3E5);
  static const Color adminDanger = error;
  static const Color adminDangerSoft = Color(0xFFFBEDE9);
}

class AppTheme {
  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.adminPrimary,
      brightness: Brightness.light,
    ).copyWith(
      primary: AppColors.adminPrimary,
      onPrimary: Colors.white,
      primaryContainer: AppColors.primarySoft,
      onPrimaryContainer: AppColors.textDark,
      secondary: AppColors.skyAccent,
      onSecondary: Colors.white,
      secondaryContainer: AppColors.primarySoft,
      onSecondaryContainer: AppColors.textDark,
      tertiary: AppColors.mauve,
      onTertiary: Colors.black,
      surface: AppColors.surface,
      onSurface: AppColors.textDark,
      onSurfaceVariant: AppColors.textGray,
      outline: AppColors.textGray,
      outlineVariant: AppColors.border,
      error: AppColors.error,
    );
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
    final base = ThemeData(useMaterial3: true, colorScheme: scheme);
    return base.copyWith(
      scaffoldBackgroundColor: AppColors.background,
      textTheme: base.textTheme.apply(bodyColor: AppColors.textDark, displayColor: AppColors.textDark),
      dividerColor: AppColors.border,
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: AppColors.adminPrimary,
        selectionColor: Color(0x66006BC7),
        selectionHandleColor: AppColors.adminPrimary,
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface, surfaceTintColor: Colors.transparent, elevation: 1,
        shadowColor: AppColors.shadow.withValues(alpha: .12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      appBarTheme: const AppBarTheme(backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textDark, surfaceTintColor: Colors.transparent, elevation: 0),
      dialogTheme: DialogThemeData(backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22))),
      inputDecorationTheme: InputDecorationTheme(
        filled: true, fillColor: AppColors.surfaceMuted,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        labelStyle: const TextStyle(color: AppColors.textGray),
        hintStyle: const TextStyle(color: AppColors.textGray),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.adminPrimary, width: 2)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.adminPrimary, foregroundColor: Colors.white,
        disabledBackgroundColor: AppColors.border, disabledForegroundColor: AppColors.textGray,
        elevation: 0, minimumSize: const Size(44, 44), shape: shape)),
      filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(
        shape: shape, minimumSize: const Size(44, 44))),
      outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.adminPrimary, side: const BorderSide(color: AppColors.border),
        shape: shape, minimumSize: const Size(44, 44))),
      dataTableTheme: const DataTableThemeData(
        headingRowColor: WidgetStatePropertyAll(AppColors.primarySoft),
        headingTextStyle: TextStyle(color: AppColors.textDark, fontWeight: FontWeight.w700),
        dividerThickness: 0.6),
    );
  }
}
