import 'dart:ui';

import 'package:flutter/material.dart';

import 'app_colors.dart';

abstract final class AppTheme {
  static ThemeData light() {
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppPalette.primary,
      onPrimary: AppPalette.onPrimary,
      primaryContainer: AppPalette.primaryContainer,
      onPrimaryContainer: AppPalette.onPrimaryContainer,
      secondary: AppPalette.secondary,
      onSecondary: AppPalette.onSecondary,
      secondaryContainer: AppPalette.accentContainer,
      onSecondaryContainer: AppPalette.onAccentContainer,
      tertiary: AppPalette.accent,
      onTertiary: AppPalette.onAccent,
      tertiaryContainer: AppPalette.accentContainer,
      onTertiaryContainer: AppPalette.onAccentContainer,
      error: AppPalette.error,
      onError: AppPalette.onPrimary,
      errorContainer: AppPalette.errorContainer,
      onErrorContainer: AppPalette.error,
      surface: AppPalette.surface,
      onSurface: AppPalette.onSurface,
      surfaceContainerHighest: AppPalette.surfaceVariant,
      outline: AppPalette.outline,
      outlineVariant: AppPalette.outline,
      shadow: AppPalette.onSurface,
      scrim: AppPalette.scrim,
      inverseSurface: AppPalette.onSurface,
      onInverseSurface: AppPalette.surface,
      inversePrimary: AppPalette.accent,
      surfaceTint: AppPalette.primary,
    );

    const tabular = [FontFeature.tabularFigures()];

    final baseText = ThemeData.light().textTheme;

    final textTheme = baseText.copyWith(
      displaySmall: const TextStyle(
        fontSize: 34,
        fontWeight: FontWeight.w700,
        height: 1.2,
        color: AppPalette.onSurface,
        fontFeatures: tabular,
      ),
      headlineSmall: const TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        height: 1.25,
        color: AppPalette.onSurface,
      ),
      titleLarge: const TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        height: 1.3,
        color: AppPalette.onSurface,
      ),
      titleMedium: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 1.3,
        color: AppPalette.onSurface,
      ),
      titleSmall: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 1.3,
        color: AppPalette.onSurface,
      ),
      bodyLarge: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        height: 1.4,
        color: AppPalette.onSurface,
      ),
      bodyMedium: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.4,
        color: AppPalette.onSurface,
      ),
      bodySmall: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        height: 1.4,
        color: AppPalette.onSurfaceMuted,
      ),
      labelLarge: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 1.2,
        color: AppPalette.onSurface,
      ),
      labelMedium: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        height: 1.2,
        color: AppPalette.onSurfaceMuted,
      ),
      labelSmall: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w500,
        height: 1.2,
        color: AppPalette.onSurfaceMuted,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppPalette.background,
      textTheme: textTheme,
      extensions: const [NutriColors.light],
      appBarTheme: AppBarTheme(
        backgroundColor: AppPalette.background,
        foregroundColor: AppPalette.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        surfaceTintColor: AppPalette.background,
        titleTextStyle: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        shape: const Border(
          bottom: BorderSide(color: Color(0x33C9D8CF), width: 0.7),
        ),
      ),
      cardTheme: CardThemeData(
        color: AppPalette.surface,
        elevation: 1.5,
        shadowColor: AppPalette.onSurface.withValues(alpha: 0.10),
        surfaceTintColor: AppPalette.surface,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Color(0x66C9D8CF), width: 0.8),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppPalette.surfaceVariant,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppPalette.outline, width: 0.7),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppPalette.primary, width: 1.4),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppPalette.error, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppPalette.error, width: 1.4),
        ),
        labelStyle: textTheme.bodyMedium,
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: AppPalette.onSurfaceMuted,
        ),
        errorStyle: textTheme.bodySmall?.copyWith(color: AppPalette.error),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppPalette.primary,
          foregroundColor: AppPalette.onPrimary,
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: textTheme.labelLarge?.copyWith(color: AppPalette.onPrimary),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppPalette.primary,
          minimumSize: const Size.fromHeight(44),
          backgroundColor: AppPalette.surface,
          side: const BorderSide(color: AppPalette.outline),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppPalette.secondary,
          minimumSize: const Size(48, 48),
          textStyle: textTheme.labelLarge?.copyWith(
            color: AppPalette.secondary,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppPalette.surfaceVariant,
        selectedColor: AppPalette.primaryContainer,
        side: const BorderSide(color: Color(0x88C9D8CF), width: 0.8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(999),
        ),
        labelStyle: textTheme.labelMedium!.copyWith(
          color: AppPalette.onSurface,
        ),
        secondaryLabelStyle: textTheme.labelMedium!.copyWith(
          color: AppPalette.onPrimaryContainer,
          fontWeight: FontWeight.w600,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppPalette.surface,
        surfaceTintColor: AppPalette.surface,
        indicatorColor: AppPalette.primaryContainer,
        height: 68,
        labelTextStyle: WidgetStatePropertyAll(
          textTheme.labelMedium?.copyWith(color: AppPalette.onSurface),
        ),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? AppPalette.primary : AppPalette.onSurfaceMuted,
            size: 24,
          );
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: AppPalette.surface,
        indicatorColor: AppPalette.primaryContainer,
        selectedIconTheme: const IconThemeData(color: AppPalette.primary),
        unselectedIconTheme:
            const IconThemeData(color: AppPalette.onSurfaceMuted),
        selectedLabelTextStyle: textTheme.labelMedium?.copyWith(
          color: AppPalette.primary,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelTextStyle: textTheme.labelMedium,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppPalette.surface,
        surfaceTintColor: AppPalette.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        showDragHandle: true,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppPalette.surface,
        surfaceTintColor: AppPalette.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppPalette.onSurface,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: AppPalette.surface,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppPalette.outline,
        thickness: 0.7,
        space: 1,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppPalette.primary,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          textStyle: WidgetStatePropertyAll(textTheme.labelMedium),
        ),
      ),
    );
  }

  static ThemeData dark() {
    const scheme = ColorScheme(
      brightness: Brightness.dark,
      primary: AppDarkPalette.primary,
      onPrimary: AppDarkPalette.onPrimary,
      primaryContainer: AppDarkPalette.primaryContainer,
      onPrimaryContainer: AppDarkPalette.onPrimaryContainer,
      secondary: AppDarkPalette.secondary,
      onSecondary: AppDarkPalette.onSecondary,
      secondaryContainer: AppDarkPalette.accentContainer,
      onSecondaryContainer: AppDarkPalette.onAccentContainer,
      tertiary: AppDarkPalette.accent,
      onTertiary: AppDarkPalette.onAccent,
      tertiaryContainer: AppDarkPalette.accentContainer,
      onTertiaryContainer: AppDarkPalette.onAccentContainer,
      error: AppDarkPalette.error,
      onError: AppDarkPalette.onPrimary,
      errorContainer: AppDarkPalette.errorContainer,
      onErrorContainer: AppDarkPalette.error,
      surface: AppDarkPalette.surface,
      onSurface: AppDarkPalette.onSurface,
      surfaceContainerHighest: AppDarkPalette.surfaceVariant,
      outline: AppDarkPalette.outline,
      outlineVariant: AppDarkPalette.outline,
      shadow: Colors.black,
      scrim: AppDarkPalette.scrim,
      inverseSurface: AppDarkPalette.onSurface,
      onInverseSurface: AppDarkPalette.background,
      inversePrimary: AppDarkPalette.primaryContainer,
      surfaceTint: AppDarkPalette.surface,
    );

    const tabular = [FontFeature.tabularFigures()];
    final baseText = ThemeData.dark().textTheme;

    final textTheme = baseText.copyWith(
      displaySmall: const TextStyle(
        fontSize: 34,
        fontWeight: FontWeight.w700,
        height: 1.2,
        color: AppDarkPalette.onSurface,
        fontFeatures: tabular,
      ),
      headlineSmall: const TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        height: 1.25,
        color: AppDarkPalette.onSurface,
      ),
      titleLarge: const TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        height: 1.3,
        color: AppDarkPalette.onSurface,
      ),
      titleMedium: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 1.3,
        color: AppDarkPalette.onSurface,
      ),
      titleSmall: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 1.3,
        color: AppDarkPalette.onSurface,
      ),
      bodyLarge: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        height: 1.4,
        color: AppDarkPalette.onSurface,
      ),
      bodyMedium: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.4,
        color: AppDarkPalette.onSurface,
      ),
      bodySmall: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        height: 1.4,
        color: AppDarkPalette.onSurfaceMuted,
      ),
      labelLarge: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 1.2,
        color: AppDarkPalette.onSurface,
      ),
      labelMedium: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        height: 1.2,
        color: AppDarkPalette.onSurfaceMuted,
      ),
      labelSmall: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w500,
        height: 1.2,
        color: AppDarkPalette.onSurfaceMuted,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppDarkPalette.background,
      textTheme: textTheme,
      extensions: const [NutriColors.dark],
      appBarTheme: AppBarTheme(
        backgroundColor: AppDarkPalette.background,
        foregroundColor: AppDarkPalette.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        surfaceTintColor: AppDarkPalette.background,
        titleTextStyle: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        shape: const Border(
          bottom: BorderSide(color: Color(0x6628362F), width: 0.7),
        ),
      ),
      cardTheme: CardThemeData(
        color: AppDarkPalette.surface,
        elevation: 0,
        shadowColor: Colors.black,
        surfaceTintColor: AppDarkPalette.surface,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppDarkPalette.outline, width: 0.8),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppDarkPalette.surfaceVariant,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppDarkPalette.outline, width: 0.8),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppDarkPalette.primary, width: 1.4),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppDarkPalette.error, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppDarkPalette.error, width: 1.4),
        ),
        labelStyle: textTheme.bodyMedium,
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: AppDarkPalette.onSurfaceMuted,
        ),
        errorStyle: textTheme.bodySmall?.copyWith(color: AppDarkPalette.error),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppDarkPalette.primary,
          foregroundColor: AppDarkPalette.onPrimary,
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: textTheme.labelLarge?.copyWith(color: AppDarkPalette.onPrimary),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppDarkPalette.primary,
          minimumSize: const Size.fromHeight(44),
          backgroundColor: AppDarkPalette.surface,
          side: const BorderSide(color: AppDarkPalette.outline),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppDarkPalette.secondary,
          minimumSize: const Size(48, 48),
          textStyle: textTheme.labelLarge?.copyWith(
            color: AppDarkPalette.secondary,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppDarkPalette.surfaceVariant,
        selectedColor: AppDarkPalette.primaryContainer,
        side: const BorderSide(color: AppDarkPalette.outline, width: 0.8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(999),
        ),
        labelStyle: textTheme.labelMedium!.copyWith(
          color: AppDarkPalette.onSurface,
        ),
        secondaryLabelStyle: textTheme.labelMedium!.copyWith(
          color: AppDarkPalette.onPrimaryContainer,
          fontWeight: FontWeight.w600,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppDarkPalette.background,
        surfaceTintColor: AppDarkPalette.background,
        indicatorColor: AppDarkPalette.primaryContainer,
        height: 68,
        labelTextStyle: WidgetStatePropertyAll(
          textTheme.labelMedium?.copyWith(color: AppDarkPalette.onSurface),
        ),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected
                ? AppDarkPalette.primary
                : AppDarkPalette.onSurfaceMuted,
            size: 24,
          );
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: AppDarkPalette.background,
        indicatorColor: AppDarkPalette.primaryContainer,
        selectedIconTheme: const IconThemeData(color: AppDarkPalette.primary),
        unselectedIconTheme:
            const IconThemeData(color: AppDarkPalette.onSurfaceMuted),
        selectedLabelTextStyle: textTheme.labelMedium?.copyWith(
          color: AppDarkPalette.primary,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelTextStyle: textTheme.labelMedium,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppDarkPalette.surface,
        surfaceTintColor: AppDarkPalette.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        showDragHandle: true,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppDarkPalette.surface,
        surfaceTintColor: AppDarkPalette.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppDarkPalette.surfaceVariant,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: AppDarkPalette.onSurface,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppDarkPalette.outline,
        thickness: 0.7,
        space: 1,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppDarkPalette.primary,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          textStyle: WidgetStatePropertyAll(textTheme.labelMedium),
        ),
      ),
    );
  }
}
