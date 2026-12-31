import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/app_validators.dart';
import '../../../../core/widgets/app_icon.dart';
import '../../../../core/widgets/controls/button_format.dart';
import '../../../../core/widgets/controls/text_field_format.dart';
import '../../../../core/widgets/controls/tonal_pill.dart';
import '../../../../core/widgets/overlays/bottom_sheet_format.dart';
import '../../../settings/presentation/providers/settings_provider.dart';
import '../../domain/entities/sale.dart';
import 'cash_change_calculator.dart';
import 'transfer_info_card.dart';

// Hoja glass para registrar abono parcial o liquidar saldo pendiente de un ticket
class DeliverApartadoSheet {
  static Future<void> show({
    required BuildContext context,
    required Sale sale,
    required NumberFormat currencyFormatter,
    required Future<void> Function({
      required double amount,
      required String paymentMethod,
      required double feeAmount,
      required bool markDelivered,
    })
    onConfirm,
  }) {
    final customer = sale.customerName?.isNotEmpty == true
        ? sale.customerName!
        : 'Cliente general';
    final pending = sale.pendingBalance > 0
        ? sale.pendingBalance
        : sale.totalAmount;
    final formKey = GlobalKey<FormState>();
    final amountController = TextEditingController(
      text: pending.toStringAsFixed(2),
    );
    final cashController = TextEditingController();
    final cardFeePct = ProviderScope.containerOf(context, listen: false).read(settingsProvider).cardFeePercent;
    var selectedMethod = 'Efectivo';
    var markDelivered = sale.isApartado;

    return BottomSheetFormat.show(
      context: context,
      title: sale.isApartado ? 'Registrar pago de apartado' : 'Registrar abono',
      subtitle: 'Cliente: $customer',
      builder: (ctx) => StatefulBuilder(
        builder: (context, setSheetState) {
          final currentAmount =
              double.tryParse(amountController.text.trim()) ?? pending;
          return Form(
            key: formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Saldo pendiente',
                      style: context.textTheme.bodyMedium,
                    ),
                    Text(
                      currencyFormatter.format(pending),
                      style: context.textTheme.headlineSmall?.copyWith(
                        color: context.colorScheme.error,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text('Monto a abonar *', style: context.textTheme.labelMedium),
                const SizedBox(height: AppSpacing.xxs),
                TextFieldFormat(
                  controller: amountController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    prefixIcon: Padding(
                      padding: EdgeInsets.all(12),
                      child: AppIcon(AppIcons.dollar, size: 18),
                    ),
                  ),
                  onChanged: (_) => setSheetState(() {}),
                  validator: (val) {
                    final err = AppValidators.positiveNumber(
                      val,
                      requiredMessage: 'Ingresa un monto mayor a 0',
                      message: 'Ingresa un monto mayor a 0',
                    );
                    if (err != null) return err;
                    return double.parse(val!.trim()) > pending + 0.009
                        ? 'No puede superar el saldo pendiente'
                        : null;
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                Text('Método de pago', style: context.textTheme.labelMedium),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.xs,
                  children: ['Efectivo', 'Tarjeta', 'Transferencia'].map((
                    method,
                  ) {
                    final isSelected = selectedMethod == method;
                    return AppChoiceChip(
                      label: Text(method),
                      selected: isSelected,
                      showCheckmark: false,
                      selectedColor: context.colorScheme.onSurface,
                      labelStyle: TextStyle(
                        color: isSelected
                            ? context.colorScheme.surface
                            : context.colorScheme.onSurface,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                      backgroundColor: AppColor.tonalBg(context),
                      side: BorderSide(color: AppColor.tonalBorder(context)),
                      onSelected: (val) {
                        if (val) setSheetState(() => selectedMethod = method);
                      },
                    );
                  }).toList(),
                ),
                if (selectedMethod == 'Efectivo') ...[
                  const SizedBox(height: AppSpacing.sm),
                  CashChangeCalculator(
                    total: currentAmount,
                    controller: cashController,
                    currencyFormatter: currencyFormatter,
                  ),
                ] else if (selectedMethod == 'Transferencia') ...[
                  const SizedBox(height: AppSpacing.sm),
                  TransferInfoCard(amount: currentAmount),
                ] else if (selectedMethod == 'Tarjeta' && cardFeePct > 0) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Builder(builder: (_) {
                    final fee = currentAmount * (cardFeePct / 100.0);
                    final net = (currentAmount - fee).clamp(0.0, double.infinity);
                    return Container(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      decoration: BoxDecoration(
                        color: AppColor.tonalBg(context),
                        borderRadius: AppSpacing.borderSmall,
                        border: Border.all(color: AppColor.tonalBorder(context)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Comisión (${cardFeePct % 1 == 0 ? cardFeePct.toInt() : cardFeePct}%)', style: context.textTheme.bodySmall),
                          Text(
                            '-${currencyFormatter.format(fee)} · Recibes ${currencyFormatter.format(net)}',
                            style: context.textTheme.labelSmall?.copyWith(color: context.colorScheme.primary),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
                if (sale.isApartado) ...[
                  const SizedBox(height: AppSpacing.sm),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      'Marcar como entregado',
                      style: context.textTheme.bodyMedium,
                    ),
                    value: markDelivered,
                    onChanged: (val) =>
                        setSheetState(() => markDelivered = val),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                ButtonFormat(
                  label: markDelivered
                      ? 'Registrar pago y entregar'
                      : 'Registrar abono',
                  icon: AppIcon(
                    AppIcons.check,
                    size: 18,
                    color: context.colorScheme.surface,
                  ),
                  isExpanded: true,
                  onPressed: () async {
                    if (!formKey.currentState!.validate()) return;
                    final amt = double.parse(amountController.text.trim());
                    final fee = selectedMethod == 'Tarjeta' && cardFeePct > 0 ? amt * (cardFeePct / 100.0) : 0.0;
                    Navigator.pop(ctx);
                    await onConfirm(
                      amount: amt,
                      paymentMethod: selectedMethod,
                      feeAmount: fee,
                      markDelivered: markDelivered,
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
}
