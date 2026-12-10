import 'package:flutter/material.dart';

import 'package:pawtime/theme/app_colors.dart';

/// Light and dark themes. Text that sits directly on the page has no fixed
/// color, so it takes `onSurface` from the active theme:
/// navy in light mode, white in dark mode. Cards stay white in both.
class AppTheme {
  static ThemeData get light => _build(
    ColorScheme.fromSeed(seedColor: AppColors.navy)
        .copyWith(onSurface: AppColors.navy),
    AppColors.background,
  );

  static ThemeData get dark => _build(
    ColorScheme.fromSeed(
      seedColor: AppColors.navy,
      brightness: Brightness.dark,
    ).copyWith(
      primary: AppColors.lime,
      onPrimary: AppColors.navy,
      onSurface: AppColors.darkText,
      surface: AppColors.darkCard,
    ),
    AppColors.darkBackground,
  );

  static ThemeData _build(ColorScheme scheme, Color background) {
    return ThemeData(
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      useMaterial3: true,
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: scheme.onSurface,
        scrolledUnderElevation: 0,
      ),
      // White input fields in both themes -> grey labels and icons
      inputDecorationTheme: const InputDecorationTheme(
        labelStyle: TextStyle(color: AppColors.muted),
        floatingLabelStyle: TextStyle(color: AppColors.muted),
        hintStyle: TextStyle(color: AppColors.muted),
        prefixIconColor: AppColors.muted,
        suffixIconColor: AppColors.muted,
      ),
    );
  }
}
