import 'package:flutter/material.dart';
import '../../theme/app_color.dart';

// Pastilla numérica compacta para contadores en filtros
class BadgeFormat extends StatelessWidget {
  final int count;
  final bool selected;

  const BadgeFormat.count({
    super.key,
    required this.count,
    required this.selected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: selected
            ? context.colorScheme.surface.withValues(alpha: 0.18)
            : AppColor.tonalBg(context),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        count > 99 ? '99+' : '$count',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: selected ? context.colorScheme.surface : context.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
