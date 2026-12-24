import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_icon.dart';
import '../../../../core/widgets/controls/button_format.dart';
import '../../../../core/widgets/layout/container_format.dart';
import '../../../../core/widgets/layout/scaffold_format.dart';
import '../providers/sale_riverpod.dart';

// Superpone CartSummaryBar con glass real midiendo su altura para reservar margen exacto
class CartFloatingLayout extends StatefulWidget {
  final SaleState saleState;
  final NumberFormat currencyFormatter;
  final VoidCallback onClear;
  final VoidCallback onCheckout;
  final Widget Function(BuildContext context, double bottomPadding) builder;

  const CartFloatingLayout({
    super.key,
    required this.saleState,
    required this.currencyFormatter,
    required this.onClear,
    required this.onCheckout,
    required this.builder,
  });

  @override
  State<CartFloatingLayout> createState() => _CartFloatingLayoutState();
}

class _CartFloatingLayoutState extends State<CartFloatingLayout> {
  final _barKey = GlobalKey();
  double _barHeight = 0;

  void _measureBar() {
    if (widget.saleState.cartItems.isEmpty) {
      if (_barHeight != 0 && mounted) setState(() => _barHeight = 0);
      return;
    }
    final box = _barKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final next = box.size.height + AppSpacing.xs;
    if ((next - _barHeight).abs() > 0.5 && mounted)
      setState(() => _barHeight = next);
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) => _measureBar());
    final showCart = widget.saleState.cartItems.isNotEmpty;
    final bottomPadding = ScaffoldFormat.bottomPadding(
      context,
      extra: showCart ? _barHeight : 0,
    );

    return Stack(
      children: [
        widget.builder(context, bottomPadding),
        if (showCart)
          Positioned(
            left: AppSpacing.md,
            right: AppSpacing.md,
            bottom: MediaQuery.paddingOf(context).bottom + AppSpacing.xs,
            child: KeyedSubtree(
              key: _barKey,
              child: CartSummaryBar(
                saleState: widget.saleState,
                currencyFormatter: widget.currencyFormatter,
                onClear: widget.onClear,
                onCheckout: widget.onCheckout,
              ),
            ),
          ),
      ],
    );
  }
}

// Barra flotante glass difuminada del carrito con aviso claro cuando se aplican combos
class CartSummaryBar extends StatelessWidget {
  final SaleState saleState;
  final NumberFormat currencyFormatter;
  final VoidCallback onClear;
  final VoidCallback onCheckout;

  const CartSummaryBar({
    super.key,
    required this.saleState,
    required this.currencyFormatter,
    required this.onClear,
    required this.onCheckout,
  });

  @override
  Widget build(BuildContext context) {
    final applied = saleState.appliedCombos;
    final isOrder = saleState.cartHasOutOfStock;
    final totalSaved = saleState.totalDiscountAmount;
    final hasAnyDiscount = totalSaved > 0;
    final String discountLabel;
    if (applied.length == 1 &&
        saleState.bundleSavings <= 0 &&
        saleState.discountAmount <= 0) {
      discountLabel =
          'Combo "${applied.first.name}" aplicado · -${currencyFormatter.format(totalSaved)}';
    } else if (applied.isEmpty &&
        saleState.appliedBundles.length == 1 &&
        saleState.discountAmount <= 0) {
      discountLabel =
          'Precio por cantidad: ${saleState.appliedBundles.first.productName} · -${currencyFormatter.format(totalSaved)}';
    } else if (applied.isEmpty &&
        saleState.appliedBundles.isEmpty &&
        saleState.discountAmount > 0) {
      final pct = saleState.eventDiscountPercent.toStringAsFixed(
        saleState.eventDiscountPercent % 1 == 0 ? 0 : 1,
      );
      discountLabel =
          'Descuento evento -$pct% · -${currencyFormatter.format(totalSaved)}';
    } else {
      discountLabel =
          'Descuentos aplicados · -${currencyFormatter.format(totalSaved)}';
    }

    return RepaintBoundary(
      child: ClipRRect(
        borderRadius: AppSpacing.borderMedium,
        child: GlassSurface(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs,
          ),
          borderRadius: AppSpacing.borderMedium,
          borderColor: hasAnyDiscount
              ? AppColor.navActiveBorder(context)
              : null,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isOrder) ...[
                Row(
                  children: [
                    AppIcon(
                      AppIcons.package,
                      size: 14,
                      color: AppColor.orderDot(context),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Sin stock · Se guarda como pedido',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.textTheme.labelSmall?.copyWith(
                          color: AppColor.orderDot(context),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                Divider(height: 10, color: AppColor.divider(context)),
              ],
              if (hasAnyDiscount) ...[
                Row(
                  children: [
                    AppIcon(
                      AppIcons.layers,
                      size: 14,
                      color: context.colorScheme.primary,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        discountLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.textTheme.labelSmall?.copyWith(
                          color: context.colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                Divider(height: 10, color: AppColor.divider(context)),
              ],
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: context.colorScheme.onSurface,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: AppIcon(
                        AppIcons.bag,
                        size: 18,
                        color: context.colorScheme.surface,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${saleState.totalItemCount} ${saleState.totalItemCount == 1 ? "artículo" : "artículos"}',
                          style: context.textTheme.labelSmall,
                        ),
                        Text(
                          currencyFormatter.format(saleState.totalAmount),
                          style: context.textTheme.titleMedium?.copyWith(
                            color: context.colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Vaciar carrito',
                    icon: AppIcon(
                      AppIcons.delete,
                      size: 20,
                      color: context.colorScheme.error,
                    ),
                    onPressed: onClear,
                  ),
                  const SizedBox(width: AppSpacing.xxs),
                  ButtonFormat(
                    label: isOrder ? 'Revisar pedido' : 'Cobrar orden',
                    onPressed: onCheckout,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
