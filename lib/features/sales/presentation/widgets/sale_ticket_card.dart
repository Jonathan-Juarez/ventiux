import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/app_icon.dart';
import '../../../../core/widgets/display/status_indicator.dart';
import '../../../../core/widgets/layout/container_format.dart';
import '../../domain/entities/sale.dart';
import 'ticket_details_sheet.dart';

// Tarjeta de ticket con cabecera amplia y pie separado para estado y pago
class SaleTicketCard extends StatelessWidget {
  final Sale sale;
  final String? statusDetail;
  final Color? statusColorOverride;
  final bool canDeliver;
  final Map<int, int> stockByProductId;
  final Map<int, int> loyaltyGoalByProductId;
  final NumberFormat currencyFormatter;
  final VoidCallback onViewReceipt;
  final VoidCallback onRegisterPayment;
  final VoidCallback onMarkDelivered;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const SaleTicketCard({
    super.key,
    required this.sale,
    this.statusDetail,
    this.statusColorOverride,
    this.canDeliver = true,
    this.stockByProductId = const {},
    this.loyaltyGoalByProductId = const {},
    required this.currencyFormatter,
    required this.onViewReceipt,
    required this.onRegisterPayment,
    required this.onMarkDelivered,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final relativeDate = DateFormatterHelper.formatRelativeOrFriendly(sale.dateTime);
    final customer = sale.customerName?.isNotEmpty == true ? sale.customerName! : 'Cliente general';
    final statusColor = statusColorOverride ??
        (sale.isApartado
            ? AppColor.pendingDot(context)
            : (sale.isPedido ? AppColor.orderDot(context) : AppColor.activeDot(context)));
    final leadingIcon = sale.isApartado
        ? AppIcons.bookmark
        : (sale.isPedido ? AppIcons.package : AppIcons.receipt);
    final leadingColor = sale.isApartado
        ? AppColor.pendingDot(context)
        : (sale.isPedido ? AppColor.orderDot(context) : AppColor.activeDot(context));

    return ContainerFormat(
      padding: const EdgeInsets.fromLTRB(AppSpacing.sm, AppSpacing.sm, AppSpacing.sm, AppSpacing.xs),
      onTap: () => TicketDetailsSheet.show(
        context: context,
        sale: sale,
        canDeliver: canDeliver,
        stockByProductId: stockByProductId,
        loyaltyGoalByProductId: loyaltyGoalByProductId,
        currencyFormatter: currencyFormatter,
        onViewReceipt: onViewReceipt,
        onRegisterPayment: onRegisterPayment,
        onMarkDelivered: onMarkDelivered,
        onEdit: onEdit,
        onDelete: onDelete,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(color: AppColor.tonalBg(context), borderRadius: AppSpacing.borderSmall),
                child: Center(child: AppIcon(leadingIcon, size: 18, color: leadingColor)),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      customer,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.textTheme.titleMedium?.copyWith(fontSize: 15),
                    ),
                    const SizedBox(height: 2),
                    Text(relativeDate, style: context.textTheme.bodySmall),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                currencyFormatter.format(sale.totalAmount),
                style: context.textTheme.titleSmall?.copyWith(color: context.colorScheme.onSurface),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Divider(height: 1, color: AppColor.divider(context)),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              Expanded(
                child: StatusIndicator(
                  label: statusDetail ?? sale.status,
                  dotColor: statusColor,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                sale.isPendingPayment
                    ? 'Debe ${currencyFormatter.format(sale.pendingBalance)}'
                    : (sale.isPaidApartado ? 'Pagado · ${sale.paymentMethod}' : sale.paymentMethod),
                style: context.textTheme.labelSmall?.copyWith(
                  color: sale.isPendingPayment ? context.colorScheme.error : context.colorScheme.onSurfaceVariant,
                  fontWeight: sale.isPendingPayment ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
