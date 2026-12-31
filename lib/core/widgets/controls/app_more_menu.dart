import 'package:flutter/material.dart';
import '../../theme/app_color.dart';
import '../../theme/app_spacing.dart';
import '../app_icon.dart';
import 'press_scale.dart';

class AppMoreMenuItem {
  final String value;
  final String label;
  final IconData icon;
  final bool isDanger;

  const AppMoreMenuItem({
    required this.value,
    required this.label,
    required this.icon,
    this.isDanger = false,
  });
}

// Botón circular de menú contextual compartido para productos, combos y jornadas
class AppMoreMenu extends StatelessWidget {
  final String tooltip;
  final List<AppMoreMenuItem> items;
  final ValueChanged<String> onSelected;
  final Color? backgroundColor;
  final double size;

  const AppMoreMenu({
    super.key,
    required this.tooltip,
    required this.items,
    required this.onSelected,
    this.backgroundColor,
    this.size = 32,
  });

  @override
  Widget build(BuildContext context) {
    return PressScale(
      scale: 0.90,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: backgroundColor ?? AppColor.glassBg(context),
          shape: BoxShape.circle,
        ),
        child: PopupMenuButton<String>(
          tooltip: tooltip,
          padding: EdgeInsets.zero,
          icon: AppIcon(AppIcons.more, size: 17, color: context.colorScheme.onSurface),
          onSelected: onSelected,
          itemBuilder: (ctx) => [
            for (final item in items)
              PopupMenuItem(
                value: item.value,
                child: Row(
                  children: [
                    AppIcon(item.icon, size: 16, color: item.isDanger ? ctx.colorScheme.error : null),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      item.label,
                      style: item.isDanger ? TextStyle(color: ctx.colorScheme.error) : null,
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
