import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../theme/app_color.dart';
import '../../theme/app_spacing.dart';
import '../app_icon.dart';

// Selector de fecha basado en el estilo global de campos de entrada
class DateFieldFormat extends StatelessWidget {
  final DateTime value;
  final ValueChanged<DateTime> onChanged;
  final DateTime? firstDate;
  final DateTime? lastDate;
  final String actionLabel;

  const DateFieldFormat({
    super.key,
    required this.value,
    required this.onChanged,
    this.firstDate,
    this.lastDate,
    this.actionLabel = 'Cambiar fecha',
  });

  @override
  Widget build(BuildContext context) {
    final dateStr = DateFormat('dd/MM/yyyy', 'es').format(value);
    return InkWell(
      borderRadius: AppSpacing.borderSmall,
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: value,
          firstDate: firstDate ?? DateTime(2020),
          lastDate: lastDate ?? DateTime(2035),
        );
        if (picked != null) onChanged(picked);
      },
      child: InputDecorator(
        decoration: const InputDecoration(),
        child: Row(
          children: [
            AppIcon(
              AppIcons.calendar,
              size: 18,
              color: context.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(child: Text(dateStr, style: context.textTheme.bodyLarge)),
            Text(
              actionLabel,
              style: context.textTheme.labelMedium?.copyWith(
                color: context.colorScheme.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
