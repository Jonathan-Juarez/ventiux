import 'package:flutter/material.dart';
import 'app_spacing.dart';

extension ThemeContextX on BuildContext {
  ThemeData get theme => Theme.of(this);
  ColorScheme get colorScheme => Theme.of(this).colorScheme;
  TextTheme get textTheme => Theme.of(this).textTheme;
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
}

// Paleta 60-30-10 y helpers glassmorphism adaptativos para claro y oscuro
abstract final class AppColor {
  static const double glassBlur = 14;

  static const Color primaryLight = Color(0xFF1B5E20);
  static const Color primaryDark = Color(0xFF66BB6A);
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF0F172A);

  static const Color errorLight = Color(0xFFC62828);
  static const Color errorDark = Color(0xFFEF5350);

  // Colores semánticos reservados para puntos de estado operativos
  static const Color statusActive = Color(0xFF2E7D32);
  static const Color statusActiveDark = Color(0xFF66BB6A);
  static const Color statusPending = Color(0xFFE65100);
  static const Color statusPendingDark = Color(0xFFFFA726);
  static const Color statusClosed = Color(0xFFC62828);
  static const Color statusClosedDark = Color(0xFFEF5350);
  static const Color statusOrder = Color(0xFF1565C0);
  static const Color statusOrderDark = Color(0xFF64B5F6);

  static Color accent(BuildContext context) => context.colorScheme.primary;

  static Color activeDot(BuildContext context) => context.isDark ? statusActiveDark : statusActive;
  static Color pendingDot(BuildContext context) => context.isDark ? statusPendingDark : statusPending;
  static Color closedDot(BuildContext context) => context.isDark ? statusClosedDark : statusClosed;
  static Color orderDot(BuildContext context) => context.isDark ? statusOrderDark : statusOrder;

  static Color glassBg(BuildContext context) => context.isDark
      ? const Color(0xFF132018).withValues(alpha: 0.56)
      : const Color(0xFFFFFFFF).withValues(alpha: 0.78);

  static Color glassStroke(BuildContext context) => context.isDark
      ? Colors.white.withValues(alpha: 0.14)
      : const Color(0xFF0F172A).withValues(alpha: 0.14);

  static Color glassBarrierColor(BuildContext context) => context.isDark
      ? Colors.black.withValues(alpha: 0.48)
      : const Color(0xFF0F172A).withValues(alpha: 0.24);

  static LinearGradient backgroundGradient(BuildContext context) {
    if (context.isDark) {
      return const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF07110B), Color(0xFF0C1811), Color(0xFF0A1412)],
      );
    }
    return const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFDDE5E1), Color(0xFFE4E9EC), Color(0xFFDCE3E7)],
    );
  }

  static BoxDecoration glassDecoration(
    BuildContext context, {
    BorderRadius? borderRadius,
    Color? borderColor,
    double? borderWidth,
    bool withShadow = true,
    bool solidFallback = false,
  }) {
    final isDark = context.isDark;
    final colors = isDark
        ? (solidFallback
            ? const [Color(0xFF1A2920), Color(0xFF101B15)]
            : [
                const Color(0xFF1A2920).withValues(alpha: 0.62),
                const Color(0xFF101B15).withValues(alpha: 0.50),
              ])
        : (solidFallback
            ? const [Color(0xFFF6F9F7), Color(0xFFEEF3F1)]
            : [
                Colors.white.withValues(alpha: 0.80),
                Colors.white.withValues(alpha: 0.66),
              ]);
    return BoxDecoration(
      borderRadius: borderRadius ?? AppSpacing.borderLarge,
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: colors,
      ),
      border: Border.all(color: borderColor ?? glassStroke(context), width: borderWidth ?? 1),
      boxShadow: withShadow
          ? [
              BoxShadow(
                color: isDark
                    ? Colors.black.withValues(alpha: 0.28)
                    : const Color(0xFF0F172A).withValues(alpha: 0.09),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ]
          : null,
    );
  }

  static Color tonalBg(BuildContext context) =>
      context.colorScheme.onSurface.withValues(alpha: 0.06);

  static Color tonalBorder(BuildContext context) =>
      context.colorScheme.onSurface.withValues(alpha: 0.14);

  static Color navActiveBg(BuildContext context) =>
      accent(context).withValues(alpha: context.isDark ? 0.20 : 0.14);

  static Color navActiveBorder(BuildContext context) =>
      accent(context).withValues(alpha: context.isDark ? 0.30 : 0.24);

  static Color navActiveFg(BuildContext context) => context.colorScheme.onSurface;

  // Burbuja cristalina neutra 3D para navegación activa con fallback tonal en modo ligero
  static BoxDecoration navActiveDecoration(BuildContext context, {required bool glassEnabled}) {
    final isDark = context.isDark;
    if (!glassEnabled) {
      return BoxDecoration(
        color: context.colorScheme.onSurface.withValues(alpha: isDark ? 0.12 : 0.07),
        borderRadius: AppSpacing.borderPill,
        border: Border.all(
          color: context.colorScheme.onSurface.withValues(alpha: isDark ? 0.18 : 0.12),
        ),
      );
    }
    if (isDark) {
      return BoxDecoration(
        borderRadius: AppSpacing.borderPill,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [0.0, 0.25, 0.72, 1.0],
          colors: [
            Colors.white.withValues(alpha: 0.34),
            Colors.white.withValues(alpha: 0.10),
            const Color(0xFF020617).withValues(alpha: 0.20),
            Colors.white.withValues(alpha: 0.22),
          ],
        ),
        border: Border.all(color: Colors.white.withValues(alpha: 0.32)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.45),
            blurRadius: 12,
            offset: const Offset(0, 4),
            blurStyle: BlurStyle.outer,
          ),
        ],
      );
    }
    return BoxDecoration(
      borderRadius: AppSpacing.borderPill,
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        stops: [0.0, 0.5, 1.0],
        colors: [Color(0xE0FFFFFF), Color(0x9CEAF0F7), Color(0xCCFFFFFF)],
      ),
      border: Border.all(color: const Color(0x1A0F172A)),
      boxShadow: const [
        BoxShadow(color: Color(0x140F172A), blurRadius: 8, offset: Offset(0, 2)),
      ],
    );
  }

  static Color divider(BuildContext context) =>
      context.colorScheme.onSurface.withValues(alpha: context.isDark ? 0.10 : 0.08);
}
