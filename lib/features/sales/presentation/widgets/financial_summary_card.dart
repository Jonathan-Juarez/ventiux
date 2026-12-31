import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_icon.dart';

// Tarjeta protagonista sólida con Total cobrado (coincide con los métodos de pago) y acceso a Inversión
class FinancialSummaryCard extends StatelessWidget {
  final bool isActive;
  final double collectedTotal;
  final double grossSales;
  final double expenses;
  final double netProfit;
  final double extraProfitTotal;
  final double cashTotal;
  final double cardTotal;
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
    required this.cashTotal,
    required this.cardTotal,
    required this.transferTotal,
    this.pendingApartadosTotal = 0.0,
    this.pendingApartadosCount = 0,
    this.cashCounted,
    required this.currencyFormatter,
    required this.onTapInvestment,
    this.onToggleStatus,
  });

  @override
  Widget build(BuildContext context) {
    final whiteMuted = AppColor.white.withValues(alpha: 0.78);
    final whiteDivider = AppColor.white.withValues(alpha: 0.20);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          margin: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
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
                color: const Color(
                  0xFF1B5E20,
                ).withValues(alpha: context.isDark ? 0.36 : 0.24),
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
                    child: Text(
                      'Total cobrado',
                      style: TextStyle(fontSize: 12, color: whiteMuted),
                    ),
                  ),
                  Material(
                    color: AppColor.white.withValues(alpha: 0.16),
                    borderRadius: AppSpacing.borderPill,
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      borderRadius: AppSpacing.borderPill,
                      onTap: onToggleStatus,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: isActive
                                    ? const Color(0xFF81C784)
                                    : const Color(0xFFFFB74D),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              isActive ? 'Activa' : 'Finalizada',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppColor.white,
                              ),
                            ),
                            if (onToggleStatus != null) ...[
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.swap_horiz_rounded,
                                size: 13,
                                color: AppColor.white,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 2),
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
              const SizedBox(height: AppSpacing.sm),
              Divider(color: whiteDivider, height: 1),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Ganancia neta',
                          style: TextStyle(fontSize: 11, color: whiteMuted),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          currencyFormatter.format(netProfit),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: AppColor.white,
                          ),
                        ),
                        if (extraProfitTotal > 0)
                          Text(
                            'Incluye +${currencyFormatter.format(extraProfitTotal)} extra',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 10, color: whiteMuted),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Material(
                      color: AppColor.white.withValues(alpha: 0.12),
                      borderRadius: AppSpacing.borderSmall,
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        borderRadius: AppSpacing.borderSmall,
                        onTap: onTapInvestment,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: 6,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Inversión',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: whiteMuted,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      expenses > 0
                                          ? '-${currencyFormatter.format(expenses)}'
                                          : currencyFormatter.format(expenses),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: AppColor.white.withValues(
                                          alpha: 0.90,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.chevron_right_rounded,
                                color: AppColor.white,
                                size: 20,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.xs,
            AppSpacing.md,
            AppSpacing.xxs,
          ),
          child: Text(
            'Cobrado por método',
            style: context.textTheme.labelSmall,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Row(
            children: [
              Expanded(
                child: _MethodMetric(
                  label: 'Efectivo',
                  amount: currencyFormatter.format(cashTotal),
                  icon: AppIcons.cash,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: _MethodMetric(
                  label: 'Tarjeta',
                  amount: currencyFormatter.format(cardTotal),
                  icon: AppIcons.card,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: _MethodMetric(
                  label: 'Transf.',
                  amount: currencyFormatter.format(transferTotal),
                  icon: AppIcons.transfer,
                ),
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

class _MethodMetric extends StatelessWidget {
  final String label;
  final String amount;
  final IconData icon;

  const _MethodMetric({
    required this.label,
    required this.amount,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: AppColor.tonalBg(context),
        borderRadius: AppSpacing.borderSmall,
        border: Border.all(color: AppColor.tonalBorder(context)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AppIcon(
                icon,
                size: 14,
                color: context.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: AppSpacing.xxs),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textTheme.labelSmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            amount,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.textTheme.labelLarge?.copyWith(fontSize: 13),
          ),
        ],
      ),
    );
  }
}
