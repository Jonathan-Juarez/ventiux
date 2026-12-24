import 'package:flutter/material.dart';
import '../../theme/app_color.dart';
import '../../theme/app_spacing.dart';

// Pastilla tonal reutilizable para acciones rápidas sin fondo opaco de Material 3
class TonalPill extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const TonalPill({super.key, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColor.tonalBg(context),
      shape: RoundedRectangleBorder(
        borderRadius: AppSpacing.borderPill,
        side: BorderSide(color: AppColor.tonalBorder(context)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 8),
          child: Text(label, style: context.textTheme.labelMedium),
        ),
      ),
    );
  }
}
