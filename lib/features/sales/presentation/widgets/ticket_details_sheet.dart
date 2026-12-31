import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/database/database_helper.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/app_icon.dart';
import '../../../../core/widgets/controls/button_format.dart';
import '../../../../core/widgets/controls/press_scale.dart';
import '../../../../core/widgets/display/status_indicator.dart';
import '../../../../core/widgets/overlays/bottom_sheet_format.dart';
import '../../data/sources/sale_local_datasource.dart';
import '../../domain/entities/sale.dart';

// Hoja de detalle de ticket con historial de abonos y acciones sin apilar modales
class TicketDetailsSheet {
  static Future<void> show({
    required BuildContext context,
    required Sale sale,
    bool canDeliver = true,
    Map<int, int> stockByProductId = const {},
    Map<int, int> loyaltyGoalByProductId = const {},
    required NumberFormat currencyFormatter,
    required VoidCallback onViewReceipt,
    required VoidCallback onRegisterPayment,
    required VoidCallback onMarkDelivered,
    required VoidCallback onEdit,
    required VoidCallback onDelete,
  }) {
    final customer = sale.customerName?.isNotEmpty == true ? sale.customerName! : 'Cliente general';
    final relativeDate = DateFormatterHelper.formatRelativeOrFriendly(sale.dateTime);

    return BottomSheetFormat.show(
      context: context,
      title: customer,
      subtitle: relativeDate,
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              StatusIndicator(
                label: sale.status,
                dotColor: sale.isPedido
                    ? AppColor.orderDot(ctx)
                    : (sale.isApartado ? AppColor.pendingDot(ctx) : AppColor.activeDot(ctx)),
              ),
              Text(
                sale.isPendingPayment
                    ? 'Debe ${currencyFormatter.format(sale.pendingBalance)}'
                    : (sale.isPaidApartado ? 'Pagado · ${sale.paymentMethod}' : sale.paymentMethod),
                style: ctx.textTheme.labelSmall?.copyWith(
                  color: sale.isPendingPayment ? ctx.colorScheme.error : ctx.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Divider(color: AppColor.divider(ctx)),
          const SizedBox(height: AppSpacing.xs),
          Text('Productos', style: ctx.textTheme.labelMedium),
          const SizedBox(height: AppSpacing.xxs),
          for (final item in sale.items)
            Builder(
              builder: (_) {
                final available = stockByProductId[item.productId] ?? 0;
                final missing = sale.isPedido ? item.quantity - available : 0;
                final loyaltyGoal = loyaltyGoalByProductId[item.productId] ?? 0;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${item.quantity}x ${item.productName}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: ctx.textTheme.bodyMedium,
                            ),
                            if (missing > 0)
                              Text(
                                available <= 0 ? 'Sin stock' : 'Faltan $missing',
                                style: ctx.textTheme.labelSmall?.copyWith(color: AppColor.orderDot(ctx)),
                              ),
                            if (!sale.isPedido && loyaltyGoal >= 2 && sale.customerId != null && item.unitPrice > 0)
                              Text(
                                '+${item.quantity} ${item.quantity == 1 ? "sello" : "sellos"}',
                                style: ctx.textTheme.labelSmall?.copyWith(color: ctx.colorScheme.primary),
                              ),
                          ],
                        ),
                      ),
                      Text(currencyFormatter.format(item.subtotal), style: ctx.textTheme.labelLarge),
                    ],
                  ),
                );
              },
            ),
          if (sale.id != null && sale.customerId != null)
            FutureBuilder<List<({String productName, int unitsRedeemed})>>(
              future: SaleLocalDataSource(DatabaseHelper.instance).getLoyaltyRedemptionsForSale(sale.id!),
              builder: (_, snap) {
                final redemptions = snap.data;
                if (redemptions == null || redemptions.isEmpty) return const SizedBox.shrink();
                return Container(
                  margin: const EdgeInsets.only(top: AppSpacing.xs),
                  padding: const EdgeInsets.all(AppSpacing.xs),
                  decoration: BoxDecoration(
                    color: AppColor.navActiveBg(ctx),
                    borderRadius: AppSpacing.borderSmall,
                    border: Border.all(color: AppColor.navActiveBorder(ctx)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Canjeado en este ticket',
                        style: ctx.textTheme.labelSmall?.copyWith(color: ctx.colorScheme.primary, fontWeight: FontWeight.w700),
                      ),
                      for (final r in redemptions)
                        Text(
                          '-${r.unitsRedeemed} sellos de ${r.productName}',
                          style: ctx.textTheme.bodySmall?.copyWith(color: ctx.colorScheme.onSurface),
                        ),
                    ],
                  ),
                );
              },
            ),
          if (sale.discountSummary != null && sale.discountSummary!.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            for (final line in sale.discountSummary!.split('\n'))
              Builder(builder: (_) {
                final parts = line.split('|');
                final label = parts.first;
                final amount = parts.length > 1 ? (double.tryParse(parts[1]) ?? 0.0) : 0.0;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 1.5),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ctx.textTheme.bodySmall?.copyWith(color: ctx.colorScheme.primary),
                        ),
                      ),
                      Text(
                        '-${currencyFormatter.format(amount)}',
                        style: ctx.textTheme.labelMedium?.copyWith(color: ctx.colorScheme.primary),
                      ),
                    ],
                  ),
                );
              }),
          ] else if (sale.discountAmount > 0) ...[
            const SizedBox(height: AppSpacing.xs),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Descuento aplicado', style: ctx.textTheme.bodySmall?.copyWith(color: ctx.colorScheme.primary)),
                Text(
                  '-${currencyFormatter.format(sale.discountAmount)}',
                  style: ctx.textTheme.labelMedium?.copyWith(color: ctx.colorScheme.primary),
                ),
              ],
            ),
          ],
          if (sale.extraProfit > 0) ...[
            const SizedBox(height: AppSpacing.xs),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Ganancia extra', style: ctx.textTheme.bodySmall),
                Text(
                  '+${currencyFormatter.format(sale.extraProfit)}',
                  style: ctx.textTheme.labelMedium?.copyWith(color: ctx.colorScheme.primary),
                ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.xs),
          Divider(color: AppColor.divider(ctx)),
          const SizedBox(height: AppSpacing.xxs),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Total de la venta', style: ctx.textTheme.titleSmall),
              Text(
                currencyFormatter.format(sale.totalAmount),
                style: ctx.textTheme.titleLarge?.copyWith(color: ctx.colorScheme.onSurface),
              ),
            ],
          ),
          if (sale.payments.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Divider(color: AppColor.divider(ctx)),
            const SizedBox(height: AppSpacing.xs),
            Text('Pagos y neto recibido', style: ctx.textTheme.labelMedium),
            const SizedBox(height: AppSpacing.xxs),
            for (final p in sale.payments)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        '${p.paymentMethod} · ${DateFormat('dd/MM HH:mm', 'es').format(p.dateTime)}',
                        style: ctx.textTheme.bodySmall,
                      ),
                    ),
                    Text(
                      currencyFormatter.format(p.amount),
                      style: ctx.textTheme.labelMedium?.copyWith(color: ctx.colorScheme.onSurface),
                    ),
                  ],
                ),
              ),
            Builder(
              builder: (_) {
                final totalFees = sale.payments.fold<double>(0.0, (s, p) => s + p.feeAmount);
                final netReceived = (sale.totalPaid - totalFees).clamp(0.0, double.infinity);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (totalFees > 0) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Comisión de terminal', style: ctx.textTheme.bodySmall),
                            Text(
                              '-${currencyFormatter.format(totalFees)}',
                              style: ctx.textTheme.labelMedium?.copyWith(color: ctx.colorScheme.error),
                            ),
                          ],
                        ),
                      ),
                      Divider(height: AppSpacing.sm, color: AppColor.divider(ctx)),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Neto recibido', style: ctx.textTheme.titleSmall),
                          Text(
                            currencyFormatter.format(netReceived),
                            style: ctx.textTheme.titleMedium?.copyWith(color: ctx.colorScheme.primary),
                          ),
                        ],
                      ),
                    ],
                    if (sale.isPendingPayment)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Saldo pendiente', style: ctx.textTheme.bodySmall),
                            Text(
                              currencyFormatter.format(sale.pendingBalance),
                              style: ctx.textTheme.labelMedium?.copyWith(color: ctx.colorScheme.error),
                            ),
                          ],
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
          if (sale.notes != null && sale.notes!.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Divider(color: AppColor.divider(ctx)),
            const SizedBox(height: AppSpacing.xs),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppIcon(AppIcons.note, size: 15, color: ctx.colorScheme.onSurfaceVariant),
                const SizedBox(width: AppSpacing.xs),
                Expanded(child: Text(sale.notes!, style: ctx.textTheme.bodySmall)),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          if (sale.isPendingPayment) ...[
            ButtonFormat(
              label: 'Registrar abono',
              isExpanded: true,
              icon: AppIcon(AppIcons.dollar, size: 16, color: ctx.colorScheme.surface),
              onPressed: () {
                Navigator.pop(ctx);
                onRegisterPayment();
              },
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
          if (sale.isApartado || sale.isPedido) ...[
            ButtonFormat(
              label: 'Marcar entregado',
              variant: sale.isPendingPayment ? ButtonFormatVariant.secondary : ButtonFormatVariant.primary,
              isExpanded: true,
              icon: AppIcon(
                AppIcons.check,
                size: 16,
                color: !canDeliver
                    ? ctx.colorScheme.onSurfaceVariant.withValues(alpha: 0.45)
                    : (sale.isPendingPayment ? ctx.colorScheme.onSurface : ctx.colorScheme.surface),
              ),
              onPressed: canDeliver
                  ? () {
                      Navigator.pop(ctx);
                      onMarkDelivered();
                    }
                  : null,
            ),
            if (sale.isPedido && !canDeliver) ...[
              const SizedBox(height: AppSpacing.xxs),
              Text(
                'Actualiza el stock antes de entregar este pedido.',
                style: ctx.textTheme.bodySmall?.copyWith(color: ctx.colorScheme.error),
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: AppSpacing.xs),
          ],
          Row(
            children: [
              Expanded(
                child: ButtonFormat(
                  label: 'Ver ticket',
                  variant: ButtonFormatVariant.secondary,
                  isExpanded: true,
                  icon: AppIcon(AppIcons.receipt, size: 16, color: ctx.colorScheme.onSurface),
                  onPressed: () {
                    Navigator.pop(ctx);
                    onViewReceipt();
                  },
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              PressScale(
                scale: 0.90,
                child: IconButton.filledTonal(
                  tooltip: 'Editar venta',
                  style: IconButton.styleFrom(
                    backgroundColor: AppColor.tonalBg(ctx),
                    minimumSize: const Size(48, 48),
                    shape: CircleBorder(side: BorderSide(color: AppColor.tonalBorder(ctx))),
                  ),
                  icon: AppIcon(AppIcons.edit, size: 18, color: ctx.colorScheme.onSurface),
                  onPressed: () {
                    Navigator.pop(ctx);
                    onEdit();
                  },
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              PressScale(
                scale: 0.90,
                child: IconButton.filledTonal(
                  tooltip: 'Eliminar ticket',
                  style: IconButton.styleFrom(
                    backgroundColor: ctx.colorScheme.error.withValues(alpha: 0.14),
                    minimumSize: const Size(48, 48),
                    shape: CircleBorder(side: BorderSide(color: ctx.colorScheme.error.withValues(alpha: 0.28))),
                  ),
                  icon: AppIcon(AppIcons.delete, size: 18, color: ctx.colorScheme.error),
                  onPressed: () {
                    Navigator.pop(ctx);
                    onDelete();
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
