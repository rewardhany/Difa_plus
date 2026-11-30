import 'package:flutter/material.dart';
import '../../models/disability_profile.dart';
import 'app_theme.dart';

/// Menghasilkan varian ThemeData berdasarkan kategori disabilitas
/// (UC-03 menyimpan, UC-04 memuat). Semua varian dibangun di atas
/// AppTheme.base, jadi desain tetap sama dan yang berubah hanya
/// bagian aksesibilitasnya.
class AccessibleTheme {
  AccessibleTheme._();

  static ThemeData resolve(List<DisabilityCategory> categories) {
    if (categories.isEmpty) return AppTheme.base;

    // Prioritas netra paling tinggi: kontras tinggi + teks besar.
    if (categories.contains(DisabilityCategory.netra)) {
      return _highContrastLargeText();
    }
    if (categories.contains(DisabilityCategory.fisik)) {
      return _largeTapTargets();
    }
    return AppTheme.base;
  }

  static ThemeData _highContrastLargeText() {
    final base = AppTheme.base;
    const contrastBlue = Color(0xFF0000BA);
    final resolvedTextTheme =
        Typography.material2021().black.merge(base.textTheme);

    return base.copyWith(
      colorScheme: const ColorScheme.highContrastLight(),
      scaffoldBackgroundColor: Colors.white,
      appBarTheme: base.appBarTheme.copyWith(backgroundColor: Colors.white),
      textTheme: _scaleTextTheme(resolvedTextTheme, 1.3),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: base.elevatedButtonTheme.style!.merge(
          ElevatedButton.styleFrom(
            backgroundColor: contrastBlue,
            foregroundColor: Colors.white,
            textStyle:
                const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            minimumSize: const Size.fromHeight(60),
          ),
        ),
      ),
    );
  }

  static TextTheme _scaleTextTheme(TextTheme theme, double factor) {
    TextStyle? scale(TextStyle? style, double fallbackSize) {
      if (style == null) return null;
      final size = style.fontSize ?? fallbackSize;
      return style.copyWith(fontSize: size * factor);
    }

    return theme.copyWith(
      displayLarge: scale(theme.displayLarge, 57),
      displayMedium: scale(theme.displayMedium, 45),
      displaySmall: scale(theme.displaySmall, 36),
      headlineLarge: scale(theme.headlineLarge, 32),
      headlineMedium: scale(theme.headlineMedium, 28),
      headlineSmall: scale(theme.headlineSmall, 24),
      titleLarge: scale(theme.titleLarge, 22),
      titleMedium: scale(theme.titleMedium, 16),
      titleSmall: scale(theme.titleSmall, 14),
      bodyLarge: scale(theme.bodyLarge, 16),
      bodyMedium: scale(theme.bodyMedium, 14),
      bodySmall: scale(theme.bodySmall, 12),
      labelLarge: scale(theme.labelLarge, 14),
      labelMedium: scale(theme.labelMedium, 12),
      labelSmall: scale(theme.labelSmall, 11),
    );
  }

  static ThemeData _largeTapTargets() {
    final base = AppTheme.base;
    return base.copyWith(
      materialTapTargetSize: MaterialTapTargetSize.padded,
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: base.elevatedButtonTheme.style!.merge(
          ElevatedButton.styleFrom(
            minimumSize: const Size.fromHeight(60),
            textStyle:
                const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }
}