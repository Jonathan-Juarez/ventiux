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
import '../../../notifications/presentation/providers/notifications_provider.dart';
import '../../../sales/presentation/providers/sale_riverpod.dart';
import '../../../sales/presentation/widgets/cart_summary_bar.dart';
import '../../../sales/presentation/widgets/checkout_sheet.dart';
import '../../domain/entities/combo.dart';
import '../../domain/entities/product.dart';
import '../providers/product_riverpod.dart';
import '../widgets/catalog_export_sheet.dart';
import '../widgets/product_details_sheet.dart';
import '../widgets/product_form_sheet.dart';
import '../widgets/product_tile_widget.dart';
import '../widgets/quick_stock_sheet.dart';

// Vista limpia de productos con buscador, categorías y detección automática de combos
class InventoryScreen extends ConsumerStatefulWidget {
  const InventoryScreen({super.key});

  @override
  ConsumerState<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends ConsumerState<InventoryScreen> {
  final _searchController = TextEditingController();
  final _currencyFormatter = NumberFormat.currency(
    locale: 'es_MX',
    symbol: '\$',
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final notifier = ref.read(productProvider.notifier);
      await notifier.loadProducts();
      await notifier.loadCombos();
      await ref.read(saleProvider.notifier).loadEvents();
      if (mounted) {
        ref
            .read(saleProvider.notifier)
            .setActiveCombos(ref.read(productProvider).combos);
        syncAppNotifications(ref);
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _confirmDeleteProduct(Product product) async {
    final confirmed = await DialogFormat.confirm(
      context: context,
      title: 'Eliminar producto',
      message: '¿Seguro que deseas eliminar "${product.name}" del catálogo?',
      confirmLabel: 'Eliminar producto',
      cancelLabel: 'Mantener',
      isDanger: true,
    );
    if (confirmed != true || !mounted || product.id == null) return;

    final ok = await ref
        .read(productProvider.notifier)
        .deleteProduct(product.id!);
    if (!mounted) return;
    SnackBarFormat().show(
      context,
      ok
          ? '"${product.name}" eliminado del catálogo.'
          : (ref.read(productProvider).errorMessage ?? 'No se pudo eliminar.'),
      isError: !ok,
    );
  }

  Future<void> _adjustStock(Product product) async {
    await QuickStockSheet.show(
      context: context,
      product: product,
      onAddStock:
          ({
            required quantityAdded,
            required investmentAmount,
            required note,
          }) async {
            if (product.id == null) return;
            final ok = await ref
                .read(productProvider.notifier)
                .addStock(
                  productId: product.id!,
                  quantityAdded: quantityAdded,
                  investmentAmount: investmentAmount,
                  note: note,
                );
            if (!mounted) return;
            if (ok) syncAppNotifications(ref);
            SnackBarFormat().show(
              context,
              ok
                  ? 'Se agregaron $quantityAdded ${product.unit} al stock.'
                  : (ref.read(productProvider).errorMessage ??
                        'No se pudo agregar stock.'),
              isError: !ok,
            );
          },
      onAdjustCount: (newStock) async {
        final ok = await ref
            .read(productProvider.notifier)
            .updateProduct(product.copyWith(stock: newStock));
        if (!mounted) return;
        if (ok) syncAppNotifications(ref);
        SnackBarFormat().show(
          context,
          ok
              ? 'Stock corregido a $newStock ${product.unit}.'
              : 'No se pudo corregir el stock.',
          isError: !ok,
        );
      },
    );
  }

  void _addProductWithComboNotice(Product product) {
    if (product.id == null) return;
    final prevState = ref.read(saleProvider);
    final prevComboSavings = prevState.comboSavings;
    final prevBundleSavings = prevState.bundleSavings;
    ref
        .read(saleProvider.notifier)
        .addToCart(
          productId: product.id!,
          productName: product.name,
          unitPrice: product.salePrice,
          maxStock: product.stock,
          bundleQuantity: product.bundleQuantity,
          bundlePrice: product.bundlePrice,
        );
    final nextState = ref.read(saleProvider);
    if (nextState.comboSavings > prevComboSavings &&
        nextState.appliedCombos.isNotEmpty) {
      final combo = nextState.appliedCombos.first;
      SnackBarFormat().show(
        context,
        'Combo "${combo.name}" aplicado (-${_currencyFormatter.format(combo.savings)})',
      );
    } else if (nextState.bundleSavings > prevBundleSavings &&
        nextState.appliedBundles.isNotEmpty) {
      final bundle = nextState.appliedBundles.firstWhere(
        (b) => b.productName == product.name,
        orElse: () => nextState.appliedBundles.first,
      );
      SnackBarFormat().show(
        context,
        'Precio por cantidad aplicado en "${bundle.productName}" (-${_currencyFormatter.format(bundle.savings)})',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final productState = ref.watch(productProvider);
    ref.watch(saleProvider.select((s) => (s.selectedEvent, s.cartItems, s.activeCombos)));
    final saleState = ref.read(saleProvider);
    ref.listen<List<Combo>>(productProvider.select((s) => s.combos), (_, next) {
      ref.read(saleProvider.notifier).setActiveCombos(next);
    });
    final isFinalized = saleState.isEventFinalized;
    final showCategoryChips = productState.availableCategories.length > 1;

    return ScaffoldFormat(
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Productos', style: context.textTheme.titleLarge),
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
            label: const Text('Producto'),
            onPressed: () => ProductFormSheet.show(context: context),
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
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            ),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Buscar por nombre o código',
                prefixIcon: const Padding(
                  padding: EdgeInsets.all(12),
                  child: AppIcon(AppIcons.search, size: 18),
                ),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        tooltip: 'Limpiar búsqueda',
                        icon: const AppIcon(AppIcons.close, size: 16),
                        onPressed: () {
                          _searchController.clear();
                          ref.read(productProvider.notifier).setSearchQuery('');
                          setState(() {});
                        },
                      )
                    : null,
              ),
              onChanged: (val) {
                ref.read(productProvider.notifier).setSearchQuery(val);
                setState(() {});
              },
            ),
          ),
          if (showCategoryChips)
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                children: [
                  for (final category in [
                    'Todas',
                    ...productState.availableCategories,
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.xs),
                      child: ChoiceChip(
                        label: Text(category),
                        selected: productState.selectedCategory == category,
                        showCheckmark: false,
                        selectedColor: context.colorScheme.onSurface,
                        labelStyle: TextStyle(
                          color: productState.selectedCategory == category
                              ? context.colorScheme.surface
                              : context.colorScheme.onSurface,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                        backgroundColor: AppColor.tonalBg(context),
                        side: BorderSide(color: AppColor.tonalBorder(context)),
                        onSelected: (val) {
                          if (val) {
                            ref
                                .read(productProvider.notifier)
                                .setSelectedCategory(category);
                          }
                        },
                      ),
                    ),
                ],
              ),
            ),
          Expanded(
            child: CartFloatingLayout(
              saleState: saleState,
              currencyFormatter: _currencyFormatter,
              onClear: () => ref.read(saleProvider.notifier).clearCart(),
              onCheckout: () => CheckoutSheet.show(
                context: context,
                currencyFormatter: _currencyFormatter,
                onSaleCompleted: () => ref.read(productProvider.notifier).loadProducts(),
              ),
              builder: (context, bottomPadding) => RefreshIndicator(
                  onRefresh: () async {
                    await ref.read(productProvider.notifier).loadProducts();
                    await ref.read(productProvider.notifier).loadCombos();
                    await ref.read(saleProvider.notifier).loadEvents();
                  },
                  child: productState.isLoading
                      ? const _InventorySkeletonList()
                      : productState.products.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: [
                            SizedBox(
                              height: MediaQuery.sizeOf(context).height * 0.45,
                              child: const _EmptyInventoryView(),
                            ),
                          ],
                        )
                      : LayoutBuilder(
                          builder: (ctx, constraints) {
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
                              itemCount: productState.products.length,
                              itemBuilder: (ctx, index) {
                                final product = productState.products[index];
                                final inCart =
                                    saleState.cartItems[product.id]?.quantity ??
                                    0;
                                return ProductTileWidget(
                                  product: product,
                                  inCartQty: inCart,
                                  currencyFormatter: _currencyFormatter,
                                  isJornadaFinalizada: isFinalized,
                                  onViewDetails: () => ProductDetailsSheet.show(
                                    context: context,
                                    product: product,
                                    currencyFormatter: _currencyFormatter,
                                  ),
                                  onAdd: () =>
                                      _addProductWithComboNotice(product),
                                  onDecrease: () {
                                    if (product.id == null) return;
                                    ref
                                        .read(saleProvider.notifier)
                                        .decreaseQuantity(product.id!);
                                  },
                                  onAdjustStock: () => _adjustStock(product),
                                  onEdit: () => ProductFormSheet.show(
                                    context: context,
                                    product: product,
                                  ),
                                  onDelete: () =>
                                      _confirmDeleteProduct(product),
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

class _InventorySkeletonList extends StatelessWidget {
  const _InventorySkeletonList();

  @override
  Widget build(BuildContext context) {
    final tint = AppColor.tonalBg(context);
    return LayoutBuilder(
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
          padding: const EdgeInsets.all(AppSpacing.md),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: AppSpacing.xs,
            mainAxisSpacing: AppSpacing.xs,
            mainAxisExtent: cardWidth + 136,
          ),
          itemCount: 6,
          itemBuilder: (_, _) => ContainerFormat(
            padding: const EdgeInsets.all(AppSpacing.xs),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AspectRatio(
                  aspectRatio: 1,
                  child: Container(
                    decoration: BoxDecoration(
                      color: tint,
                      borderRadius: AppSpacing.borderSmall,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Container(
                  height: 13,
                  width: 100,
                  decoration: BoxDecoration(
                    color: tint,
                    borderRadius: AppSpacing.borderSmall,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  height: 10,
                  width: 64,
                  decoration: BoxDecoration(
                    color: tint,
                    borderRadius: AppSpacing.borderSmall,
                  ),
                ),
                const Spacer(),
                Container(
                  height: 14,
                  width: 70,
                  decoration: BoxDecoration(
                    color: tint,
                    borderRadius: AppSpacing.borderSmall,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _EmptyInventoryView extends StatelessWidget {
  const _EmptyInventoryView();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIcon(
              AppIcons.package,
              size: 48,
              color: context.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'No hay productos registrados',
              style: context.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              'Usa "+ Producto" arriba para agregar artículos al catálogo.',
              style: context.textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
