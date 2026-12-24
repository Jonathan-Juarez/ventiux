import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_icon.dart';
import '../../../../core/widgets/display/status_indicator.dart';
import '../../../../core/widgets/layout/container_format.dart';
import '../../../../core/widgets/layout/scaffold_format.dart';
import '../../../../core/widgets/overlays/dialog_format.dart';
import '../../../../core/widgets/overlays/snack_bar_format.dart';
import '../../../sales/presentation/providers/sale_riverpod.dart';
import '../../../sales/presentation/widgets/cart_summary_bar.dart';
import '../../../sales/presentation/widgets/checkout_sheet.dart';
import '../../domain/entities/combo.dart';
import '../providers/product_riverpod.dart';
import '../widgets/catalog_export_sheet.dart';
import '../widgets/combo_details_sheet.dart';
import '../widgets/combo_form_sheet.dart';
import '../widgets/combo_tile_widget.dart';

// Vista independiente de combos con fotos superpuestas y detección automática en carrito
class CombosScreen extends ConsumerWidget {
  const CombosScreen({super.key});

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    Combo combo,
  ) async {
    final confirmed = await DialogFormat.confirm(
      context: context,
      title: 'Eliminar combo',
      message: '¿Seguro que deseas eliminar el combo "${combo.name}"?',
      confirmLabel: 'Eliminar combo',
      cancelLabel: 'Mantener',
      isDanger: true,
    );
    if (confirmed != true || !context.mounted || combo.id == null) return;
    final ok = await ref.read(productProvider.notifier).deleteCombo(combo.id!);
    if (!context.mounted) return;
    SnackBarFormat().show(
      context,
      ok
          ? 'Combo "${combo.name}" eliminado.'
          : (ref.read(productProvider).errorMessage ?? 'No se pudo eliminar.'),
      isError: !ok,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currencyFormatter = NumberFormat.currency(
      locale: 'es_MX',
      symbol: '\$',
    );
    final productState = ref.watch(productProvider);
    ref.watch(
      saleProvider.select(
        (s) => (s.selectedEvent, s.cartItems, s.activeCombos),
      ),
    );
    final saleState = ref.read(saleProvider);
    final isFinalized = saleState.isEventFinalized;
    final productsById = productState.productsById;
    final reserved = {
      for (final e in saleState.cartItems.entries) e.key: e.value.quantity,
    };
    final appliedCounts = {
      for (final a in saleState.appliedCombos) a.name: a.count,
    };

    return ScaffoldFormat(
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Combos', style: context.textTheme.titleLarge),
          Row(
            children: [
              Flexible(
                child: Text(
                  saleState.selectedEvent?.name ?? 'Sin jornada',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textTheme.labelSmall?.copyWith(
                    color: context.colorScheme.primary,
                  ),
                ),
              ),
              if (saleState.selectedEvent != null) ...[
                const SizedBox(width: AppSpacing.xs),
                StatusIndicator(
                  label: isFinalized ? 'Finalizada' : 'Activa',
                  dotColor: isFinalized
                      ? AppColor.closedDot(context)
                      : AppColor.activeDot(context),
                ),
              ],
            ],
          ),
        ],
      ),
      actions: [
        IconButton(
          tooltip: 'Exportar catálogo PDF',
          onPressed: () => CatalogExportSheet.show(context: context),
          icon: const AppIcon(AppIcons.pdf, size: 21),
        ),
        Padding(
          padding: const EdgeInsets.only(right: AppSpacing.xs),
          child: TextButton.icon(
            style: TextButton.styleFrom(
              backgroundColor: AppColor.tonalBg(context),
              foregroundColor: context.colorScheme.onSurface,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: 6,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: AppSpacing.borderPill,
                side: BorderSide(color: AppColor.tonalBorder(context)),
              ),
            ),
            icon: AppIcon(
              AppIcons.add,
              size: 17,
              color: context.colorScheme.onSurface,
            ),
            label: const Text('Combo'),
            onPressed: () => ComboFormSheet.show(context: context),
          ),
        ),
      ],
      body: Column(
        children: [
          if (isFinalized)
            ContainerFormat(
              margin: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.xs,
                AppSpacing.md,
                0,
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs,
              ),
              borderColor: AppColor.closedDot(context).withValues(alpha: 0.4),
              child: Row(
                children: [
                  AppIcon(
                    AppIcons.lock,
                    size: 16,
                    color: AppColor.closedDot(context),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      'Esta jornada está finalizada. Cambia su estado en Jornada para cobrar.',
                      style: context.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: CartFloatingLayout(
              saleState: saleState,
              currencyFormatter: currencyFormatter,
              onClear: () => ref.read(saleProvider.notifier).clearCart(),
              onCheckout: () => CheckoutSheet.show(
                context: context,
                currencyFormatter: currencyFormatter,
                onSaleCompleted: () =>
                    ref.read(productProvider.notifier).loadProducts(),
              ),
              builder: (context, bottomPadding) => RefreshIndicator(
                onRefresh: () async {
                  await ref.read(productProvider.notifier).loadProducts();
                  await ref.read(productProvider.notifier).loadCombos();
                },
                child: productState.combos.isEmpty
                    ? ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: [
                          SizedBox(
                            height: MediaQuery.sizeOf(context).height * 0.5,
                            child: Center(
                              child: Padding(
                                padding: const EdgeInsets.all(AppSpacing.lg),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    AppIcon(
                                      AppIcons.layers,
                                      size: 48,
                                      color:
                                          context.colorScheme.onSurfaceVariant,
                                    ),
                                    const SizedBox(height: AppSpacing.sm),
                                    Text(
                                      'Sin combos creados',
                                      style: context.textTheme.titleMedium,
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: AppSpacing.xxs),
                                    Text(
                                      'Usa "+ Combo" arriba para juntar 2 o más productos distintos con precio especial.',
                                      style: context.textTheme.bodySmall,
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      )
                    : LayoutBuilder(
                        builder: (_, constraints) {
                          final columns = constraints.maxWidth >= 960
                              ? 4
                              : (constraints.maxWidth >= 680 ? 3 : 2);
                          final cardWidth =
                              (constraints.maxWidth -
                                  (AppSpacing.md * 2) -
                                  (AppSpacing.xs * (columns - 1))) /
                              columns;
                          return GridView.builder(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: EdgeInsets.fromLTRB(
                              AppSpacing.md,
                              AppSpacing.xs,
                              AppSpacing.md,
                              bottomPadding,
                            ),
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: columns,
                                  crossAxisSpacing: AppSpacing.xs,
                                  mainAxisSpacing: AppSpacing.xs,
                                  mainAxisExtent: cardWidth + 136,
                                ),
                            itemCount: productState.combos.length,
                            itemBuilder: (_, index) {
                              final combo = productState.combos[index];
                              return ComboTileWidget(
                                combo: combo,
                                productsById: productsById,
                                reservedByProduct: reserved,
                                appliedInCartCount:
                                    appliedCounts[combo.name] ?? 0,
                                currencyFormatter: currencyFormatter,
                                isJornadaFinalizada: isFinalized,
                                onViewDetails: () => ComboDetailsSheet.show(
                                  context: context,
                                  combo: combo,
                                  productsById: productsById,
                                  currencyFormatter: currencyFormatter,
                                ),
                                onAddCombo: () {
                                  final added = ref
                                      .read(saleProvider.notifier)
                                      .addComboToCart(combo, productsById);
                                  if (!added) {
                                    SnackBarFormat().show(
                                      context,
                                      'Este combo tiene productos eliminados.',
                                      isError: true,
                                    );
                                  }
                                },
                                onRemoveCombo: () => ref
                                    .read(saleProvider.notifier)
                                    .removeComboFromCart(combo),
                                onEdit: () => ComboFormSheet.show(
                                  context: context,
                                  combo: combo,
                                ),
                                onDelete: () =>
                                    _confirmDelete(context, ref, combo),
                              );
                            },
                          );
                        },
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
