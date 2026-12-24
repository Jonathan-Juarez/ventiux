import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_icon.dart';
import '../../../../core/widgets/controls/text_field_format.dart';
import '../../../../core/widgets/controls/tonal_pill.dart';

// Calculadora reutilizable de cambio en efectivo con denominaciones rápidas MXN
class CashChangeCalculator extends StatefulWidget {
  final double total;
  final TextEditingController controller;
  final NumberFormat currencyFormatter;

  const CashChangeCalculator({
    super.key,
    required this.total,
    required this.controller,
    required this.currencyFormatter,
  });

  @override
  State<CashChangeCalculator> createState() => _CashChangeCalculatorState();
}

class _CashChangeCalculatorState extends State<CashChangeCalculator> {
  static const _quickAmounts = [20, 50, 100, 200, 500, 1000];

  @override
  Widget build(BuildContext context) {
    final received = double.tryParse(widget.controller.text.trim());
    final diff = received != null ? received - widget.total : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Paga con (opcional)', style: context.textTheme.labelMedium),
        const SizedBox(height: AppSpacing.xxs),
        TextFieldFormat(
          controller: widget.controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            hintText: 'Ej: 200',
            prefixIcon: Padding(padding: EdgeInsets.all(12), child: AppIcon(AppIcons.cash, size: 18)),
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xxs,
          children: [
            TonalPill(
              label: 'Exacto',
              onTap: () => setState(() => widget.controller.text = widget.total.toStringAsFixed(2)),
            ),
            for (final amount in _quickAmounts)
              TonalPill(
                label: '\$$amount',
                onTap: () => setState(() => widget.controller.text = '$amount'),
              ),
          ],
        ),
        if (diff != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(diff >= 0 ? 'Cambio a devolver' : 'Falta por cubrir', style: context.textTheme.labelMedium),
              Text(
                widget.currencyFormatter.format(diff.abs()),
                style: context.textTheme.titleMedium?.copyWith(
                  color: diff >= 0 ? context.colorScheme.primary : context.colorScheme.error,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
