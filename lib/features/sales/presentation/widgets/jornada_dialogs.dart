import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/app_validators.dart';
import '../../../../core/widgets/app_icon.dart';
import '../../../../core/widgets/controls/button_format.dart';
import '../../../../core/widgets/controls/date_field_format.dart';
import '../../../../core/widgets/controls/text_field_format.dart';
import '../../../../core/widgets/display/status_indicator.dart';
import '../../../../core/widgets/overlays/bottom_sheet_format.dart';
import '../../domain/entities/sales_event.dart';

// Hojas inferiores glass para crear/editar jornadas y gastos de preparación
class JornadaDialogs {
  static Future<void> showJornadaFormSheet({
    required BuildContext context,
    SalesEvent? existingEvent,
    List<String> lowStockProductNames = const [],
    required Future<void> Function({
      required String name,
      String? description,
      required DateTime date,
      required bool isActive,
      required double discountPercent,
    }) onSave,
  }) {
    final isEditing = existingEvent != null;
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(text: existingEvent?.name ?? '');
    final descController = TextEditingController(text: existingEvent?.description ?? '');
    final discountController = TextEditingController(
      text: (existingEvent != null && existingEvent.discountPercent > 0)
          ? existingEvent.discountPercent.toStringAsFixed(existingEvent.discountPercent % 1 == 0 ? 0 : 1)
          : '',
    );
    var selectedDate = existingEvent?.createdAt ?? DateTime.now();
    var isProcessActive = existingEvent?.isActive ?? true;

    return BottomSheetFormat.show(
      context: context,
      title: isEditing ? 'Editar jornada' : 'Nueva jornada',
      builder: (ctx) => StatefulBuilder(
        builder: (context, setSheetState) {
          return Form(
            key: formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!isEditing && lowStockProductNames.isNotEmpty) ...[
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: AppColor.tonalBg(context),
                      borderRadius: AppSpacing.borderSmall,
                      border: Border.all(color: AppColor.tonalBorder(context)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Stock bajo en ${lowStockProductNames.length} ${lowStockProductNames.length == 1 ? "producto" : "productos"}',
                          style: context.textTheme.labelMedium?.copyWith(color: context.colorScheme.error),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          lowStockProductNames.take(4).join(', ') +
                              (lowStockProductNames.length > 4 ? ' y ${lowStockProductNames.length - 4} más' : ''),
                          style: context.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                Text('Nombre de la jornada *', style: context.textTheme.labelMedium),
                const SizedBox(height: AppSpacing.xxs),
                TextFieldFormat(
                  controller: nameController,
                  decoration: const InputDecoration(hintText: 'Ej: Venta 2, Kermesse'),
                  validator: (val) => AppValidators.requiredText(val, 'Ingresa el nombre de la jornada'),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text('Fecha', style: context.textTheme.labelMedium),
                const SizedBox(height: AppSpacing.xxs),
                DateFieldFormat(
                  value: selectedDate,
                  onChanged: (picked) => setSheetState(() => selectedDate = picked),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text('Descripción (opcional)', style: context.textTheme.labelMedium),
                const SizedBox(height: AppSpacing.xxs),
                TextFieldFormat(
                  controller: descController,
                  decoration: const InputDecoration(hintText: 'Ej: Preparación de fin de semana'),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text('Descuento del evento (%) (opcional)', style: context.textTheme.labelMedium),
                const SizedBox(height: 2),
                Text(
                  'Se aplica automáticamente al total de cada cobro en esta jornada.',
                  style: context.textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpacing.xxs),
                TextFieldFormat(
                  controller: discountController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(hintText: 'Ej: 10 (deja vacío si no aplica)'),
                  validator: AppValidators.percentRange,
                ),
                // El estado solo es editable al modificar una jornada existente
                if (isEditing) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text('Estado de la jornada', style: context.textTheme.labelMedium),
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          borderRadius: AppSpacing.borderSmall,
                          onTap: () => setSheetState(() => isProcessActive = true),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                            decoration: BoxDecoration(
                              color: isProcessActive ? AppColor.navActiveBg(context) : AppColor.tonalBg(context),
                              borderRadius: AppSpacing.borderSmall,
                              border: Border.all(
                                color: isProcessActive ? AppColor.navActiveBorder(context) : AppColor.tonalBorder(context),
                              ),
                            ),
                            child: Center(
                              child: StatusIndicator(label: 'Activa', dotColor: AppColor.activeDot(context)),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: InkWell(
                          borderRadius: AppSpacing.borderSmall,
                          onTap: () => setSheetState(() => isProcessActive = false),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                            decoration: BoxDecoration(
                              color: !isProcessActive ? AppColor.navActiveBg(context) : AppColor.tonalBg(context),
                              borderRadius: AppSpacing.borderSmall,
                              border: Border.all(
                                color: !isProcessActive ? AppColor.navActiveBorder(context) : AppColor.tonalBorder(context),
                              ),
                            ),
                            child: Center(
                              child: StatusIndicator(label: 'Finalizada', dotColor: AppColor.closedDot(context)),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                ButtonFormat(
                  label: isEditing ? 'Guardar cambios' : 'Crear jornada',
                  isExpanded: true,
                  onPressed: () async {
                    if (!formKey.currentState!.validate()) return;
                    final name = nameController.text.trim();
                    final desc = descController.text.trim();
                    final discountRaw = discountController.text.trim();
                    final discount = discountRaw.isEmpty ? 0.0 : (double.tryParse(discountRaw) ?? 0.0);
                    Navigator.pop(ctx);
                    await onSave(
                      name: name,
                      description: desc.isEmpty ? null : desc,
                      date: selectedDate,
                      isActive: isEditing ? isProcessActive : true,
                      discountPercent: discount,
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  static Future<void> showExpenseFormSheet({
    required BuildContext context,
    EventExpense? existingExpense,
    required Future<void> Function(String description, double amount) onSave,
  }) {
    final isEditing = existingExpense != null;
    final formKey = GlobalKey<FormState>();
    final descController = TextEditingController(text: existingExpense?.description ?? '');
    final amountController = TextEditingController(
      text: existingExpense != null ? existingExpense.amount.toStringAsFixed(2) : '',
    );

    return BottomSheetFormat.show(
      context: context,
      title: isEditing ? 'Editar gasto' : 'Registrar gasto',
      builder: (ctx) => Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Ingrediente o insumo *', style: ctx.textTheme.labelMedium),
            const SizedBox(height: AppSpacing.xxs),
            TextFieldFormat(
              controller: descController,
              decoration: const InputDecoration(hintText: 'Ej: Queso 2 kg, tortilla 10 kg'),
              validator: (val) => AppValidators.requiredText(val, 'Ingresa el concepto del gasto'),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text('Monto invertido (MXN) *', style: ctx.textTheme.labelMedium),
            const SizedBox(height: AppSpacing.xxs),
            TextFieldFormat(
              controller: amountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                hintText: '0.00',
                prefixIcon: Padding(padding: EdgeInsets.all(12), child: AppIcon(AppIcons.dollar, size: 18)),
              ),
              validator: (val) => AppValidators.positiveNumber(
                val,
                requiredMessage: 'Ingresa un monto mayor a 0',
                message: 'Ingresa un monto mayor a 0',
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            ButtonFormat(
              label: isEditing ? 'Guardar cambios' : 'Registrar gasto',
              isExpanded: true,
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                final desc = descController.text.trim();
                final amount = double.parse(amountController.text.trim());
                Navigator.pop(ctx);
                await onSave(desc, amount);
              },
            ),
          ],
        ),
      ),
    );
  }

  // Hoja de cierre de caja al finalizar jornada comparando efectivo esperado contra contado
  static Future<void> showCloseCashSheet({
    required BuildContext context,
    required String eventName,
    required double expectedCash,
    required NumberFormat currencyFormatter,
    required Future<void> Function(double? cashCounted) onConfirm,
  }) {
    final formKey = GlobalKey<FormState>();
    final countedController = TextEditingController();

    return BottomSheetFormat.show(
      context: context,
      title: 'Finalizar jornada',
      subtitle: eventName,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setSheetState) {
          final raw = countedController.text.trim();
          final counted = raw.isEmpty ? null : double.tryParse(raw);
          final diff = counted != null ? counted - expectedCash : null;

          return Form(
            key: formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Efectivo esperado en caja', style: context.textTheme.bodyMedium),
                    Text(currencyFormatter.format(expectedCash), style: context.textTheme.titleMedium),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Text('Efectivo contado (MXN) (opcional)', style: context.textTheme.labelMedium),
                const SizedBox(height: AppSpacing.xxs),
                TextFieldFormat(
                  controller: countedController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    hintText: 'Deja vacío para cerrar sin conteo',
                    prefixIcon: Padding(padding: EdgeInsets.all(12), child: AppIcon(AppIcons.cash, size: 18)),
                  ),
                  validator: AppValidators.nonNegativeNumber,
                  onChanged: (_) => setSheetState(() {}),
                ),
                if (diff != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        diff.abs() < 0.01 ? 'Cuadre de caja' : (diff > 0 ? 'Sobrante' : 'Faltante'),
                        style: context.textTheme.labelMedium,
                      ),
                      Text(
                        diff.abs() < 0.01
                            ? 'Exacto'
                            : '${diff > 0 ? "+" : "-"}${currencyFormatter.format(diff.abs())}',
                        style: context.textTheme.titleMedium?.copyWith(
                          color: diff.abs() < 0.01 || diff > 0
                              ? context.colorScheme.primary
                              : context.colorScheme.error,
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                ButtonFormat(
                  label: 'Finalizar jornada',
                  icon: AppIcon(AppIcons.check, size: 18, color: context.colorScheme.surface),
                  isExpanded: true,
                  onPressed: () async {
                    if (!formKey.currentState!.validate()) return;
                    final parsed = countedController.text.trim().isEmpty
                        ? null
                        : double.parse(countedController.text.trim());
                    Navigator.pop(ctx);
                    await onConfirm(parsed);
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
