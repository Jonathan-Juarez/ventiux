import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_icon.dart';
import '../../../../core/widgets/controls/press_scale.dart';
import '../../../../core/widgets/overlays/bottom_sheet_format.dart';

// Tarjeta protagonista limpia con 3 desgloses independientes: Total cobrado, Ganancia neta e Inversión
class FinancialSummaryCard extends StatelessWidget {
  final bool isActive;
  final double collectedTotal;
  final double grossSales;
  final double expenses;
  final double netProfit;
  final double extraProfitTotal;
  final double extraProfitCash;
  final double extraProfitCard;
  final double extraProfitTransfer;
  final double cashTotal;
  final double cardTotal;
  final double cardFeesTotal;
  final double transferTotal;
  final double pendingApartadosTotal;
  final int pendingApartadosCount;
  final double? cashCounted;
  final NumberFormat currencyFormatter;
  final VoidCallback onTapInvestment;
  final VoidCallback? onToggleStatus;

  const FinancialSummaryCard({
    super.key,
    required this.isActive,
    required this.collectedTotal,
    required this.grossSales,
    required this.expenses,
    required this.netProfit,
    this.extraProfitTotal = 0.0,
    this.extraProfitCash = 0.0,
    this.extraProfitCard = 0.0,
    this.extraProfitTransfer = 0.0,
    required this.cashTotal,
    required this.cardTotal,
    this.cardFeesTotal = 0.0,
    required this.transferTotal,
    this.pendingApartadosTotal = 0.0,
    this.pendingApartadosCount = 0,
    this.cashCounted,
    required this.currencyFormatter,
    required this.onTapInvestment,
    this.onToggleStatus,
  });

  void _showCollectedSheet(BuildContext context) {
    final cardSubLines = <String>[
      if (cardFeesTotal > 0)
        'Comisión -${currencyFormatter.format(cardFeesTotal)} · Neto ${currencyFormatter.format(cardTotal - cardFeesTotal)}',
      if (extraProfitCard > 0) 'Incluye +${currencyFormatter.format(extraProfitCard)} extra',
    ];
    BottomSheetFormat.show(
      context: context,
      title: 'Cobrado por método',
      subtitle: 'Resumen de ingresos cobrados en la jornada',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _MethodDetailRow(
            icon: AppIcons.cash,
            label: 'Efectivo',
            amount: currencyFormatter.format(cashTotal),
            subtitle: extraProfitCash > 0 ? 'Incluye +${currencyFormatter.format(extraProfitCash)} extra' : null,
          ),
          Divider(height: AppSpacing.md, color: AppColor.divider(ctx)),
          _MethodDetailRow(
            icon: AppIcons.card,
            label: 'Tarjeta',
            amount: currencyFormatter.format(cardTotal),
            subtitle: cardSubLines.isEmpty ? null : cardSubLines.join('\n'),
          ),
          Divider(height: AppSpacing.md, color: AppColor.divider(ctx)),
          _MethodDetailRow(
            icon: AppIcons.transfer,
            label: 'Transferencia',
            amount: currencyFormatter.format(transferTotal),
            subtitle: extraProfitTransfer > 0 ? 'Incluye +${currencyFormatter.format(extraProfitTransfer)} extra' : null,
          ),
          Divider(height: AppSpacing.lg, color: AppColor.divider(ctx)),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Total cobrado', style: ctx.textTheme.titleMedium),
              Text(
                currencyFormatter.format(collectedTotal),
                style: ctx.textTheme.titleLarge?.copyWith(color: ctx.colorScheme.primary),
              ),
            ],
          ),
          if (pendingApartadosTotal > 0) ...[
            const SizedBox(height: AppSpacing.xs),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Por cobrar (apartados / abonos)', style: ctx.textTheme.bodySmall),
                Text(
                  currencyFormatter.format(pendingApartadosTotal),
                  style: ctx.textTheme.labelMedium?.copyWith(color: ctx.colorScheme.error),
                ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
        ],
      ),
    );
  }

  void _showProfitSheet(BuildContext context) {
    final collectedExtra = extraProfitCash + extraProfitCard + extraProfitTransfer;
    final productsCollected = (collectedTotal - collectedExtra).clamp(0.0, double.infinity);
    BottomSheetFormat.show(
      context: context,
      title: 'Detalle de ganancia',
      subtitle: 'Balance real de la jornada',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (collectedExtra > 0) ...[
            _BalanceRow(label: 'Cobrado en productos', value: currencyFormatter.format(productsCollected)),
            _BalanceRow(
              label: 'Ganancia extra',
              value: '+${currencyFormatter.format(collectedExtra)}',
              valueColor: ctx.colorScheme.primary,
            ),
          ] else
            _BalanceRow(label: 'Total cobrado', value: currencyFormatter.format(collectedTotal)),
          _BalanceRow(
            label: 'Inversión (productos + gastos)',
            value: expenses > 0 ? '-${currencyFormatter.format(expenses)}' : currencyFormatter.format(0),
            valueColor: expenses > 0 ? ctx.colorScheme.error : null,
          ),
          if (cardFeesTotal > 0)
            _BalanceRow(
              label: 'Comisión de terminal',
              value: '-${currencyFormatter.format(cardFeesTotal)}',
              valueColor: ctx.colorScheme.error,
            ),
          Divider(height: AppSpacing.lg, color: AppColor.divider(ctx)),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Ganancia neta', style: ctx.textTheme.titleMedium),
              Text(
                currencyFormatter.format(netProfit),
                style: ctx.textTheme.titleLarge?.copyWith(
                  color: netProfit >= 0 ? ctx.colorScheme.primary : ctx.colorScheme.error,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final whiteMuted = AppColor.white.withValues(alpha: 0.78);
    final whiteDivider = AppColor.white.withValues(alpha: 0.20);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          margin: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: AppSpacing.borderLarge,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF1B5E20), Color(0xFF134417)],
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF1B5E20).withValues(alpha: context.isDark ? 0.36 : 0.24),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      borderRadius: AppSpacing.borderSmall,
                      onTap: () => _showCollectedSheet(context),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Text('Total cobrado', style: TextStyle(fontSize: 12, color: whiteMuted)),
                      ),
                    ),
                  ),
                  PressScale(
                    child: Material(
                      color: AppColor.white.withValues(alpha: 0.16),
                      borderRadius: AppSpacing.borderPill,
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        borderRadius: AppSpacing.borderPill,
                        onTap: onToggleStatus,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: isActive ? const Color(0xFF81C784) : const Color(0xFFFFB74D),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                isActive ? 'Activa' : 'Finalizada',
                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColor.white),
                              ),
                              if (onToggleStatus != null) ...[
                                const SizedBox(width: 4),
                                const Icon(Icons.swap_horiz_rounded, size: 13, color: AppColor.white),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              PressScale(
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: AppSpacing.borderSmall,
                    onTap: () => _showCollectedSheet(context),
                    child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                currencyFormatter.format(collectedTotal),
                                style: const TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w700,
                                  color: AppColor.white,
                                  height: 1.15,
                                ),
                              ),
                              if (pendingApartadosTotal > 0) ...[
                                const SizedBox(height: 4),
                                Text(
                                  'Vendido ${currencyFormatter.format(grossSales)} · Por cobrar ${currencyFormatter.format(pendingApartadosTotal)}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: Color(0xFFFFE082),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded, color: whiteMuted, size: 22),
                      ],
                    ),
                  ),
                ),
              ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Divider(color: whiteDivider, height: 1),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: _HeroActionTile(
                      label: 'Ganancia neta',
                      value: currencyFormatter.format(netProfit),
                      mutedColor: whiteMuted,
                      onTap: () => _showProfitSheet(context),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: _HeroActionTile(
                      label: 'Inversión',
                      value: expenses > 0 ? '-${currencyFormatter.format(expenses)}' : currencyFormatter.format(expenses),
                      mutedColor: whiteMuted,
                      onTap: onTapInvestment,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (cashCounted != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Builder(
              builder: (context) {
                final diff = cashCounted! - cashTotal;
                final isExact = diff.abs() < 0.01;
                final statusColor = isExact || diff > 0 ? context.colorScheme.primary : context.colorScheme.error;
                final diffLabel = isExact
                    ? 'Cuadra exacto'
                    : '${diff > 0 ? "Sobrante +" : "Faltante -"}${currencyFormatter.format(diff.abs())}';
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
                  decoration: BoxDecoration(
                    color: AppColor.tonalBg(context),
                    borderRadius: AppSpacing.borderSmall,
                    border: Border.all(color: AppColor.tonalBorder(context)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Cierre contado: ${currencyFormatter.format(cashCounted)}', style: context.textTheme.bodySmall),
                      Text(diffLabel, style: context.textTheme.labelMedium?.copyWith(color: statusColor)),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );
  }
}

class _HeroActionTile extends StatelessWidget {
  final String label;
  final String value;
  final Color mutedColor;
  final VoidCallback onTap;

  const _HeroActionTile({
    required this.label,
    required this.value,
    required this.mutedColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return PressScale(
      child: Material(
        color: AppColor.white.withValues(alpha: 0.12),
        borderRadius: AppSpacing.borderSmall,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          borderRadius: AppSpacing.borderSmall,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 6),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: TextStyle(fontSize: 11, color: mutedColor)),
                      const SizedBox(height: 2),
                      Text(
                        value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColor.white),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: AppColor.white, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MethodDetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String amount;
  final String? subtitle;

  const _MethodDetailRow({
    required this.icon,
    required this.label,
    required this.amount,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: AppIcon(icon, size: 18, color: context.colorScheme.onSurfaceVariant),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: context.textTheme.bodyMedium),
              if (subtitle != null)
                Text(
                  subtitle!,
                  style: context.textTheme.labelSmall?.copyWith(color: context.colorScheme.onSurfaceVariant),
                ),
            ],
          ),
        ),
        Text(amount, style: context.textTheme.titleSmall),
      ],
    );
  }
}

class _BalanceRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _BalanceRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(child: Text(label, style: context.textTheme.bodyMedium)),
          Text(value, style: context.textTheme.titleSmall?.copyWith(color: valueColor)),
        ],
      ),
    );
  }
}
