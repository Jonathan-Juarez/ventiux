import 'package:flutter/material.dart';
import '../../theme/app_color.dart';
import '../app_icon.dart';

// Contador circular para campana de notificaciones y pastilla numérica para filtros
class BadgeFormat extends StatelessWidget {
  final int count;
  final VoidCallback? onPressed;
  final bool? selected;
  final String? tooltip;

  const BadgeFormat.bell({
    super.key,
    required this.count,
    required VoidCallback this.onPressed,
    this.tooltip = 'Notificaciones',
  }) : selected = null;

  const BadgeFormat.count({
    super.key,
    required this.count,
    required bool this.selected,
  })  : onPressed = null,
        tooltip = null;

  @override
  Widget build(BuildContext context) {
    if (selected != null) {
      final isSelected = selected!;
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
        decoration: BoxDecoration(
          color: isSelected
              ? context.colorScheme.surface.withValues(alpha: 0.18)
              : AppColor.tonalBg(context),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          count > 99 ? '99+' : '$count',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: isSelected ? context.colorScheme.surface : context.colorScheme.onSurfaceVariant,
          ),
        ),
      );
    }

    return Stack(
      alignment: Alignment.center,
      children: [
        IconButton(
          tooltip: tooltip,
          onPressed: onPressed,
          icon: const AppIcon(AppIcons.bell, size: 21),
        ),
        if (count > 0)
          Positioned(
            top: 6,
            right: 6,
            // Ignora el toque en el badge para que el clic caiga en el botón de la campana
            child: IgnorePointer(
              child: Container(
                width: 19,
                height: 19,
                decoration: BoxDecoration(
                  color: context.colorScheme.error,
                  shape: BoxShape.circle,
                  border: Border.all(color: context.colorScheme.surface, width: 1.8),
                ),
                alignment: Alignment.center,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Padding(
                    padding: const EdgeInsets.all(1),
                    child: Text(
                      count > 99 ? '99+' : '$count',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppColor.white,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
