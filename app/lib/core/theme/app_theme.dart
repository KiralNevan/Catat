import 'package:flutter/material.dart';

import 'colors.dart';
import 'spacing.dart';
import 'typography.dart';

class AppTheme {
  AppTheme._();

  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final scheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.lilac,
          brightness: brightness,
        ).copyWith(
          primary: AppColors.coin,
          onPrimary: AppColors.ink,
          primaryContainer: isDark
              ? AppColors.coin.withValues(alpha: 0.20)
              : AppColors.coin,
          onPrimaryContainer: AppColors.ink,
          secondary: AppColors.lilac,
          onSecondary: AppColors.ink,
          secondaryContainer: isDark
              ? AppColors.lilac.withValues(alpha: 0.24)
              : AppColors.lilacMist,
          onSecondaryContainer: isDark ? AppColors.lightText : AppColors.ink,
          tertiary: AppColors.mint,
          onTertiary: AppColors.ink,
          error: AppColors.error,
          onError: Colors.white,
          surface: isDark ? AppColors.nightMid : AppColors.paper,
          onSurface: isDark ? AppColors.lightText : AppColors.ink,
          onSurfaceVariant: isDark ? AppColors.lightMuted : AppColors.inkMuted,
          surfaceContainerLowest: isDark
              ? const Color(0xFF241C45)
              : const Color(0xFFF3EBFF),
          surfaceContainerLow: isDark
              ? const Color(0xFF2A2050)
              : const Color(0xFFF8F3FF),
          surfaceContainer: isDark
              ? const Color(0xFF312558)
              : const Color(0xFFF1E9FF),
          surfaceContainerHigh: isDark
              ? const Color(0xFF382B60)
              : const Color(0xFFEADFFB),
          surfaceContainerHighest: isDark
              ? const Color(0xFF3F316B)
              : const Color(0xFFE4D8F7),
          outline: isDark ? const Color(0xFF8A7DAF) : const Color(0xFFB7A9D0),
          outlineVariant: isDark ? const Color(0xFF4E4177) : AppColors.outline,
          shadow: AppColors.lilac,
          inverseSurface: isDark ? AppColors.paper : AppColors.nightTop,
          onInverseSurface: isDark ? AppColors.ink : AppColors.lightText,
        );

    final inputRadius = BorderRadius.circular(24);
    final inputBorder = OutlineInputBorder(
      borderRadius: inputRadius,
      borderSide: BorderSide(
        color: Colors.white.withValues(alpha: isDark ? 0.16 : 0.72),
      ),
    );
    final glassFill = Colors.white.withValues(alpha: isDark ? 0.08 : 0.48);
    final cardColor = Colors.white.withValues(alpha: isDark ? 0.07 : 0.46);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: Colors.transparent,
      canvasColor: Colors.transparent,
      textTheme: AppTypography.textTheme(scheme),
      fontFamily: AppTypography.fontFamily,
      visualDensity: VisualDensity.standard,
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: AppTypography.fontFamily,
          color: scheme.onSurface,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.4,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardColor,
        elevation: 0,
        margin: EdgeInsets.zero,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: Colors.white.withValues(alpha: isDark ? 0.14 : 0.62),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: glassFill,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        border: inputBorder,
        enabledBorder: inputBorder,
        focusedBorder: inputBorder.copyWith(
          borderSide: BorderSide(
            color: isDark ? AppColors.lilacMist : AppColors.lilac,
            width: 1.6,
          ),
        ),
        errorBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: scheme.error, width: 1.4),
        ),
        focusedErrorBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: scheme.error, width: 1.6),
        ),
        hintStyle: TextStyle(
          color: scheme.onSurfaceVariant.withValues(alpha: 0.8),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.coin,
          foregroundColor: AppColors.ink,
          disabledBackgroundColor: AppColors.coin.withValues(alpha: 0.35),
          disabledForegroundColor: AppColors.ink.withValues(alpha: 0.45),
          minimumSize: const Size.fromHeight(52),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xl,
            vertical: AppSpacing.md,
          ),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontFamily: AppTypography.fontFamily,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: isDark ? AppColors.lilacMist : AppColors.lilacDeep,
          textStyle: const TextStyle(
            fontFamily: AppTypography.fontFamily,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.onSurface,
          side: BorderSide(
            color: Colors.white.withValues(alpha: isDark ? 0.18 : 0.7),
          ),
          minimumSize: const Size.fromHeight(52),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontFamily: AppTypography.fontFamily,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: AppColors.coin,
        foregroundColor: AppColors.ink,
        elevation: 0,
        shape: const StadiumBorder(),
        extendedTextStyle: const TextStyle(
          fontFamily: AppTypography.fontFamily,
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white.withValues(alpha: isDark ? 0.12 : 0.58),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 68,
        indicatorColor: AppColors.lilac.withValues(alpha: 0.30),
        labelTextStyle: WidgetStatePropertyAll(
          TextStyle(
            fontFamily: AppTypography.fontFamily,
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: scheme.onSurface,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          return IconThemeData(
            color: states.contains(WidgetState.selected)
                ? (isDark ? AppColors.coin : AppColors.ink)
                : scheme.onSurfaceVariant,
          );
        }),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.transparent,
        modalBackgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: isDark
            ? const Color(0xFF2A2053)
            : const Color(0xFFFBF7FF),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        titleTextStyle: TextStyle(
          fontFamily: AppTypography.fontFamily,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: scheme.onSurface,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: Colors.white.withValues(alpha: isDark ? 0.12 : 0.55),
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark ? AppColors.lightText : AppColors.ink,
        contentTextStyle: TextStyle(
          fontFamily: AppTypography.fontFamily,
          color: isDark ? AppColors.ink : AppColors.lightText,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Colors.white.withValues(alpha: isDark ? 0.10 : 0.42),
        selectedColor: AppColors.lilac.withValues(alpha: 0.30),
        disabledColor: Colors.white.withValues(alpha: 0.10),
        side: BorderSide(
          color: Colors.white.withValues(alpha: isDark ? 0.16 : 0.62),
        ),
        shape: const StadiumBorder(),
        labelStyle: TextStyle(
          fontFamily: AppTypography.fontFamily,
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: scheme.onSurface,
        ),
        secondaryLabelStyle: TextStyle(
          fontFamily: AppTypography.fontFamily,
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: scheme.onSurface,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: isDark ? AppColors.lilacMist : AppColors.lilac,
        textColor: scheme.onSurface,
        subtitleTextStyle: TextStyle(
          fontFamily: AppTypography.fontFamily,
          color: scheme.onSurfaceVariant,
          fontSize: 13,
        ),
        titleTextStyle: TextStyle(
          fontFamily: AppTypography.fontFamily,
          color: scheme.onSurface,
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppColors.coin;
          return isDark ? AppColors.lightMuted : Colors.white;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.lilac.withValues(alpha: isDark ? 0.55 : 0.45);
          }
          return Colors.white.withValues(alpha: isDark ? 0.14 : 0.55);
        }),
        trackOutlineColor: WidgetStatePropertyAll(
          Colors.white.withValues(alpha: isDark ? 0.16 : 0.6),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: AppColors.lilac,
        linearTrackColor: Colors.white.withValues(alpha: isDark ? 0.12 : 0.5),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: isDark ? AppColors.coin : AppColors.lilac,
        selectionColor: AppColors.lilac.withValues(alpha: 0.25),
        selectionHandleColor: AppColors.lilac,
      ),
    );
  }
}
