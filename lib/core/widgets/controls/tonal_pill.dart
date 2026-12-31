import 'package:flutter/material.dart';
import '../../theme/app_color.dart';
import '../../theme/app_spacing.dart';
import 'press_scale.dart';

// Pastilla tonal reutilizable para acciones rápidas sin fondo opaco de Material 3
class TonalPill extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const TonalPill({super.key, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return PressScale(
      child: Material(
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
      ),
    );
  }
}

// ChoiceChip estandarizado con compresión táctil unificada
class AppChoiceChip extends StatelessWidget {
  final Widget label;
  final bool selected;
  final ValueChanged<bool>? onSelected;
  final bool showCheckmark;
  final Color? selectedColor;
  final Color? backgroundColor;
  final TextStyle? labelStyle;
  final BorderSide? side;
  final OutlinedBorder? shape;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? labelPadding;

  const AppChoiceChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected,
    this.showCheckmark = false,
    this.selectedColor,
    this.backgroundColor,
    this.labelStyle,
    this.side,
    this.shape,
    this.padding,
    this.labelPadding,
  });

  @override
  Widget build(BuildContext context) {
    return PressScale(
      enabled: onSelected != null,
      child: ChoiceChip(
        label: label,
        selected: selected,
        onSelected: onSelected,
        showCheckmark: showCheckmark,
        selectedColor: selectedColor,
        backgroundColor: backgroundColor,
        labelStyle: labelStyle,
        side: side,
        shape: shape ?? const StadiumBorder(),
        padding: padding,
        labelPadding: labelPadding,
      ),
    );
  }
}
