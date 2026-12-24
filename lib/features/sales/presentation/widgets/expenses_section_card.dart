import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_icon.dart';
import '../../../../core/widgets/controls/button_format.dart';
import '../../../../core/widgets/overlays/bottom_sheet_format.dart';
import '../../domain/entities/sales_event.dart';
import '../providers/sale_riverpod.dart';

typedef SoldProductCost = ({String productName, int quantity, double totalCost});

// Hoja reactiva de inversión automática por producto vendido y gastos extra de la jornada
class InvestmentSheet {
  static Future<void> show({
    required BuildContext context,
    required NumberFormat currencyFormatter,
    required VoidCallback onAddExpense,
    required ValueChanged<EventExpense> onEditExpense,
  }) {
    return BottomSheetFormat.show(
      context: context,
      title: 'Inversión de la jornada',
      builder: (_) => _InvestmentSheetBody(
        currencyFormatter: currencyFormatter,
        onAddExpense: onAddExpense,
        onEditExpense: onEditExpense,
      ),
    );
  }
}

class _InvestmentSheetBody extends ConsumerWidget {
  final NumberFormat currencyFormatter;
  final VoidCallback onAddExpense;
  final ValueChanged<EventExpense> onEditExpense;

  const _InvestmentSheetBody({
    required this.currencyFormatter,
    required this.onAddExpense,
    required this.onEditExpense,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saleState = ref.watch(saleProvider);
    final soldProductCosts = saleState.soldProductCosts;
    final expenses = saleState.selectedEvent?.expenses ?? const <EventExpense>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Total invertido', style: context.textTheme.bodyMedium),
            Text(
              '-${currencyFormatter.format(saleState.totalExpenses)}',
              style: context.textTheme.headlineSmall?.copyWith(color: context.colorScheme.error),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Divider(color: AppColor.divider(context)),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Por productos vendidos (se calcula solo al cobrar)',
          style: context.textTheme.labelSmall?.copyWith(color: context.colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: AppSpacing.xxs),
        if (soldProductCosts.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Text('Sin costos automáticos registrados en esta jornada.', style: context.textTheme.bodySmall),
          )
        else
          for (var i = 0; i < soldProductCosts.length; i++) ...[
            if (i > 0) Divider(color: AppColor.divider(context), height: 1),
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: AppIcon(AppIcons.lock, size: 15, color: context.colorScheme.onSurfaceVariant),
              title: Text(
                soldProductCosts[i].productName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                '${soldProductCosts[i].quantity} ${soldProductCosts[i].quantity == 1 ? "vendido" : "vendidos"}',
                style: context.textTheme.bodySmall,
              ),
              trailing: Text(
                '-${currencyFormatter.format(soldProductCosts[i].totalCost)}',
                style: context.textTheme.labelLarge?.copyWith(color: context.colorScheme.error, fontSize: 13),
              ),
            ),
          ],
        const SizedBox(height: AppSpacing.xs),
        Divider(color: AppColor.divider(context)),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Gastos extra de la jornada (gasolina, bolsas, renta...)',
          style: context.textTheme.labelSmall?.copyWith(color: context.colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: AppSpacing.xxs),
        if (expenses.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Text(
              'Sin gastos extra registrados. Usa el botón abajo si pagaste transporte u otros insumos.',
              style: context.textTheme.bodySmall,
            ),
          )
        else
          for (var i = 0; i < expenses.length; i++) ...[
            if (i > 0) Divider(color: AppColor.divider(context), height: 1),
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              onTap: () {
                Navigator.pop(context);
                onEditExpense(expenses[i]);
              },
              title: Row(
                children: [
                  Expanded(
                    child: Text(
                      expenses[i].description,
                      style: context.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                  AppIcon(AppIcons.edit, size: 14, color: context.colorScheme.onSurfaceVariant),
                ],
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '-${currencyFormatter.format(expenses[i].amount)}',
                    style: context.textTheme.labelLarge?.copyWith(color: context.colorScheme.error, fontSize: 13),
                  ),
                  IconButton(
                    tooltip: 'Eliminar gasto',
                    visualDensity: VisualDensity.compact,
                    icon: AppIcon(AppIcons.close, size: 16, color: context.colorScheme.onSurfaceVariant),
                    onPressed: () {
                      final id = expenses[i].id;
                      if (id != null) ref.read(saleProvider.notifier).deleteExpense(id);
                    },
                  ),
                ],
              ),
            ),
          ],
        const SizedBox(height: AppSpacing.md),
        ButtonFormat(
          label: 'Agregar gasto extra',
          isExpanded: true,
          icon: AppIcon(AppIcons.plus, size: 17, color: context.colorScheme.surface),
          onPressed: () {
            Navigator.pop(context);
            onAddExpense();
          },
        ),
      ],
    );
  }
}
