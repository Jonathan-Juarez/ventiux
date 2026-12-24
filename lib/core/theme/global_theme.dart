import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'app_color.dart';
import 'app_spacing.dart';

// Configuración global de temas claro y oscuro con transiciones laterales opacas
abstract final class GlobalTheme {
  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final primary = isDark ? AppColor.primaryDark : AppColor.primaryLight;
    final error = isDark ? AppColor.errorDark : AppColor.errorLight;
    final onSurface = isDark ? const Color(0xFFEAF0EC) : AppColor.black;
    final onSurfaceVariant = isDark ? const Color(0xFFA7B5AC) : const Color(0xFF4B5563);
    final surface = isDark ? const Color(0xFF0E1913) : const Color(0xFFF4F7F4);
    final stroke = isDark ? Colors.white.withValues(alpha: 0.14) : AppColor.black.withValues(alpha: 0.12);
    final fill = isDark ? onSurface.withValues(alpha: 0.05) : Colors.white.withValues(alpha: 0.52);

    final scheme = ColorScheme(
      brightness: brightness,
      primary: primary,
      onPrimary: isDark ? const Color(0xFF071A0A) : AppColor.white,
      secondary: isDark ? const Color(0xFF81C784) : const Color(0xFF2E7D32),
      onSecondary: isDark ? const Color(0xFF071A0A) : AppColor.white,
      error: error,
      onError: AppColor.white,
      surface: surface,
      onSurface: onSurface,
      onSurfaceVariant: onSurfaceVariant,
      outline: stroke,
      outlineVariant: onSurface.withValues(alpha: 0.10),
      surfaceContainerHighest: isDark ? const Color(0xFF17261E) : const Color(0xFFE6ECE7),
    );

    final pageTransitions = PageTransitionsTheme(
      builders: {
        for (final platform in TargetPlatform.values) platform: const CupertinoPageTransitionsBuilder(),
      },
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: Colors.transparent,
      pageTransitionsTheme: pageTransitions,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(fontSize: 19, fontWeight: FontWeight.w600, color: onSurface, letterSpacing: -0.2),
      ),
      textTheme: TextTheme(
        headlineSmall: TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: onSurface, height: 1.25),
        titleLarge: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: onSurface, height: 1.25),
        titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: onSurface, height: 1.3),
        titleSmall: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: onSurface, height: 1.3),
        bodyLarge: TextStyle(fontSize: 15, fontWeight: FontWeight.w400, color: onSurface, height: 1.5),
        bodyMedium: TextStyle(fontSize: 14, fontWeight: FontWeight.w400, color: onSurface, height: 1.5),
        bodySmall: TextStyle(fontSize: 12, fontWeight: FontWeight.w400, color: onSurfaceVariant, height: 1.45),
        labelLarge: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: onSurface),
        labelMedium: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: onSurfaceVariant),
        labelSmall: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: onSurfaceVariant),
      ),
      dividerTheme: DividerThemeData(color: onSurface.withValues(alpha: 0.08), thickness: 1, space: 1),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: fill,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 14),
        labelStyle: TextStyle(color: onSurfaceVariant, fontSize: 14, fontWeight: FontWeight.w400),
        hintStyle: TextStyle(color: onSurfaceVariant.withValues(alpha: 0.72), fontSize: 14),
        border: OutlineInputBorder(borderRadius: AppSpacing.borderSmall, borderSide: BorderSide(color: stroke)),
        enabledBorder: OutlineInputBorder(borderRadius: AppSpacing.borderSmall, borderSide: BorderSide(color: stroke)),
        focusedBorder: OutlineInputBorder(borderRadius: AppSpacing.borderSmall, borderSide: BorderSide(color: primary, width: 1.6)),
        errorBorder: OutlineInputBorder(borderRadius: AppSpacing.borderSmall, borderSide: BorderSide(color: error)),
        focusedErrorBorder: OutlineInputBorder(borderRadius: AppSpacing.borderSmall, borderSide: BorderSide(color: error, width: 1.6)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: onSurface,
          foregroundColor: surface,
          elevation: 0,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
          shape: RoundedRectangleBorder(borderRadius: AppSpacing.borderSmall),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: isDark ? const Color(0xFF071A0A) : AppColor.white,
          elevation: 0,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
          shape: RoundedRectangleBorder(borderRadius: AppSpacing.borderSmall),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: onSurface,
          side: BorderSide(color: stroke),
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
          shape: RoundedRectangleBorder(borderRadius: AppSpacing.borderSmall),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: onSurface,
          minimumSize: const Size(0, 44),
          shape: RoundedRectangleBorder(borderRadius: AppSpacing.borderSmall),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark ? const Color(0xFF1F3026) : AppColor.black,
        contentTextStyle: const TextStyle(color: AppColor.white, fontSize: 13, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: AppSpacing.borderSmall),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: isDark ? const Color(0xFF16241C) : AppColor.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: AppSpacing.borderMedium, side: BorderSide(color: stroke)),
      ),
      dropdownMenuTheme: DropdownMenuThemeData(
        menuStyle: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(isDark ? const Color(0xFF16241C) : AppColor.white),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: AppSpacing.borderMedium)),
        ),
      ),
    );
  }
}
