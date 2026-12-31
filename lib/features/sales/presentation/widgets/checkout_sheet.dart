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
import '../../../../core/widgets/display/status_indicator.dart';
import '../../../../core/widgets/overlays/bottom_sheet_format.dart';
import '../../../../core/widgets/overlays/snack_bar_format.dart';
import '../../../customers/data/sources/customer_local_datasource.dart';
import '../../../customers/domain/entities/customer.dart';
import '../../../customers/presentation/providers/customer_provider.dart';
import '../../../products/presentation/providers/product_riverpod.dart';
import '../../../products/presentation/widgets/product_picker_sheet.dart';
import '../../../settings/presentation/providers/settings_provider.dart';
import '../providers/sale_riverpod.dart';
import 'cash_change_calculator.dart';
import 'sale_ticket_receipt_sheet.dart';
import 'transfer_info_card.dart';

// Hoja glass de confirmación de cobro con entrega y pago independientes (contado, abono o pendiente)
class CheckoutSheet {
  static Future<void> show({
    required BuildContext context,
    required NumberFormat currencyFormatter,
    required VoidCallback onSaleCompleted,
  }) {
    final isOrder = ProviderScope.containerOf(
      context,
      listen: false,
    ).read(saleProvider).cartHasOutOfStock;
    return BottomSheetFormat.show(
      context: context,
      title: isOrder ? 'Confirmar pedido' : 'Confirmar cobro',
      builder: (_) => _CheckoutSheetBody(
        currencyFormatter: currencyFormatter,
        onSaleCompleted: onSaleCompleted,
      ),
    );
  }
}

class _CheckoutSheetBody extends ConsumerStatefulWidget {
  final NumberFormat currencyFormatter;
  final VoidCallback onSaleCompleted;

  const _CheckoutSheetBody({
    required this.currencyFormatter,
    required this.onSaleCompleted,
  });

  @override
  ConsumerState<_CheckoutSheetBody> createState() => _CheckoutSheetBodyState();
}

class _CheckoutSheetBodyState extends ConsumerState<_CheckoutSheetBody> {
  final _formKey = GlobalKey<FormState>();
  final _customerController = TextEditingController();
  final _customerFocusNode = FocusNode();
  final _notesController = TextEditingController();
  final _cashReceivedController = TextEditingController();
  final _abonoController = TextEditingController();
  final _extraProfitController = TextEditingController();
  String _paymentMethod = 'Efectivo';
  String _status = 'Entregado';
  String _paymentMode = 'Contado';
  int? _selectedCustomerId;
  bool _isSubmitting = false;
  bool _showMoreOptions = false;
  // Mapea productId origen (sellos) a la selección de regalo elegida por el vendedor
  final Map<
    int,
    ({int giftProductId, String giftProductName, int giftQty, int redemptions})
  >
  _loyaltySelections = {};
  final Map<int, int> _manualGiftsByProduct = {};

  @override
  void initState() {
    super.initState();
    _customerFocusNode.addListener(_onCustomerFocusChanged);
    if (ref.read(saleProvider).cartHasOutOfStock) _status = 'Pedido';
  }

  void _onCustomerFocusChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _customerFocusNode.removeListener(_onCustomerFocusChanged);
    _customerFocusNode.dispose();
    _customerController.dispose();
    _notesController.dispose();
    _cashReceivedController.dispose();
    _abonoController.dispose();
    _extraProfitController.dispose();
    super.dispose();
  }

  double get _extraProfit {
    final parsed = double.tryParse(_extraProfitController.text.trim()) ?? 0.0;
    return parsed > 0 ? parsed : 0.0;
  }

  int _totalManualGifts() =>
      _manualGiftsByProduct.values.fold(0, (sum, q) => sum + q);

  int _totalLoyaltyGifts() =>
      _loyaltySelections.values.fold(0, (sum, sel) => sum + sel.giftQty);

  int _loyaltyGiftQtyForProduct(int productId, {int? excludeSourceId}) =>
      _loyaltySelections.entries
          .where(
            (e) =>
                e.key != excludeSourceId && e.value.giftProductId == productId,
          )
          .fold(0, (sum, e) => sum + e.value.giftQty);

  // Calcula stock libre descontando carrito, regalos de lealtad y regalos manuales
  int _remainingStockForManualGift(
    int productId, {
    bool excludeManual = false,
    int? excludeLoyaltySourceId,
  }) {
    final product = ref.read(productProvider).productsById[productId];
    if (product == null) return 0;
    final cartQty = ref.read(saleProvider).cartItems[productId]?.quantity ?? 0;
    final loyaltyQty = _loyaltyGiftQtyForProduct(
      productId,
      excludeSourceId: excludeLoyaltySourceId,
    );
    final manualQty = excludeManual
        ? 0
        : (_manualGiftsByProduct[productId] ?? 0);
    return (product.stock - cartQty - loyaltyQty - manualQty).clamp(0, 999);
  }

  Future<void> _pickLoyaltyGift(int sourceProductId) async {
    final productsById = ref.read(productProvider).productsById;
    final available = productsById.values
        .where(
          (p) =>
              p.id != null &&
              p.isActive &&
              _remainingStockForManualGift(
                    p.id!,
                    excludeLoyaltySourceId: sourceProductId,
                  ) >
                  0,
        )
        .toList();
    if (available.isEmpty) {
      SnackBarFormat().show(
        context,
        'No hay stock disponible para elegir el regalo.',
      );
      return;
    }
    final picked = await ProductPickerSheet.show(
      context: context,
      title: 'Elegir regalo de lealtad',
      products: available,
      subtitleBuilder: (p) =>
          'Disponible: ${_remainingStockForManualGift(p.id!, excludeLoyaltySourceId: sourceProductId)}',
    );
    if (picked?.id == null || !mounted) return;
    final prevRedemptions =
        _loyaltySelections[sourceProductId]?.redemptions ?? 1;
    setState(() {
      _loyaltySelections[sourceProductId] = (
        giftProductId: picked!.id!,
        giftProductName: picked.name,
        giftQty: 1,
        redemptions: prevRedemptions,
      );
    });
  }

  Future<void> _pickManualGift() async {
    final productsById = ref.read(productProvider).productsById;
    final available = productsById.values
        .where(
          (p) =>
              p.id != null &&
              p.isActive &&
              _remainingStockForManualGift(p.id!) > 0,
        )
        .toList();
    if (available.isEmpty) {
      SnackBarFormat().show(context, 'No hay stock disponible para regalar.');
      return;
    }
    final picked = await ProductPickerSheet.show(
      context: context,
      title: 'Agregar regalo / cortesía',
      products: available,
      subtitleBuilder: (p) =>
          'Disponible: ${_remainingStockForManualGift(p.id!)}',
    );
    if (picked?.id == null || !mounted) return;
    final pid = picked!.id!;
    setState(() {
      _manualGiftsByProduct[pid] = (_manualGiftsByProduct[pid] ?? 0) + 1;
      _showMoreOptions = true;
    });
  }

  String _moreOptionsSummary() {
    final parts = <String>[];
    final manualCount = _status == 'Pedido' ? 0 : _totalManualGifts();
    if (manualCount > 0)
      parts.add('$manualCount ${manualCount == 1 ? "regalo" : "regalos"}');
    if (_extraProfit > 0)
      parts.add('+${widget.currencyFormatter.format(_extraProfit)}');
    if (_notesController.text.trim().isNotEmpty) parts.add('Nota');
    return parts.join(' · ');
  }

  bool get _requiresCustomer =>
      _status != 'Entregado' || _paymentMode != 'Contado';

  Customer? _resolvedCustomer(List<Customer> customers) {
    if (_selectedCustomerId != null) {
      for (final c in customers) {
        if (c.id == _selectedCustomerId) return c;
      }
    }
    final normalized = _customerController.text.trim().toLowerCase();
    if (normalized.isEmpty) return null;
    for (final c in customers) {
      if (c.name.trim().toLowerCase() == normalized) return c;
    }
    return null;
  }

  List<String> _buildLoyaltyLines({
    required SaleState saleState,
    required Map<int, int> currentAvailableByProduct,
    required Map<int, ({int goal, String? reward})> loyaltyConfigByProduct,
    required bool isPedido,
    Map<
          int,
          ({
            int giftProductId,
            String giftProductName,
            int giftQty,
            int redemptions,
          })
        >
        appliedSelections =
        const {},
  }) {
    if (isPedido || loyaltyConfigByProduct.isEmpty) return const [];
    final lines = <String>[];
    for (final item in saleState.cartItems.values) {
      final cfg = loyaltyConfigByProduct[item.productId];
      if (cfg == null) continue;
      final before = currentAvailableByProduct[item.productId] ?? 0;
      final sel = appliedSelections[item.productId];
      final usedStamps = (sel?.redemptions ?? 0) * cfg.goal;
      final after = (before + item.quantity - usedStamps).clamp(0, 99999);
      if (sel != null && sel.giftQty > 0 && usedStamps > 0) {
        lines.add(
          '${item.productName}: usó $usedStamps sellos → ${sel.giftQty}× ${sel.giftProductName} gratis (quedan $after de ${cfg.goal})',
        );
      } else if (after >= cfg.goal) {
        final avail = after ~/ cfg.goal;
        lines.add(
          '${item.productName}: $after de ${cfg.goal} sellos ($avail ${avail == 1 ? "canje disponible" : "canjes disponibles"})',
        );
      } else {
        lines.add('${item.productName}: $after de ${cfg.goal} sellos');
      }
    }
    return lines;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final saleState = ref.read(saleProvider);
    final extraProfit = _extraProfit;
    final total = saleState.totalAmount + extraProfit;
    final paidNow = switch (_paymentMode) {
      'Pendiente' => 0.0,
      'Abono' => double.tryParse(_abonoController.text.trim()) ?? 0.0,
      _ => total,
    };

    final customers = ref.read(customerProvider);
    final resolvedCustomer = _resolvedCustomer(customers);
    final productsById = ref.read(productProvider).productsById;
    final loyaltyConfig = <int, ({int goal, String? reward})>{
      for (final item in saleState.cartItems.values)
        if ((productsById[item.productId]?.loyaltyGoal ?? 0) >= 2)
          item.productId: (
            goal: productsById[item.productId]!.loyaltyGoal!,
            reward: productsById[item.productId]!.loyaltyReward,
          ),
    };
    List<String> loyaltyLines = const [];
    final loyaltyGifts =
        <
          ({
            int productId,
            String productName,
            int giftQty,
            int? sourceProductId,
            int unitsRedeemed,
            String? rewardNote,
          })
        >[];
    if (resolvedCustomer != null &&
        loyaltyConfig.isNotEmpty &&
        _status != 'Pedido') {
      final cards = await ref
          .read(customerProvider.notifier)
          .getCustomerLoyalty(resolvedCustomer);
      final beforeMap = {for (final c in cards) c.productId: c.availableUnits};
      final appliedSelections =
          <
            int,
            ({
              int giftProductId,
              String giftProductName,
              int giftQty,
              int redemptions,
            })
          >{};
      final reservedByGiftProduct = <int, int>{};
      for (final item in saleState.cartItems.values) {
        final cfg = loyaltyConfig[item.productId];
        final sel = _loyaltySelections[item.productId];
        if (cfg == null || sel == null || sel.giftQty <= 0) continue;
        final maxRedemptions =
            ((beforeMap[item.productId] ?? 0) + item.quantity) ~/ cfg.goal;
        final appliedRedemptions = sel.redemptions.clamp(0, maxRedemptions);
        if (appliedRedemptions <= 0) continue;
        final giftProduct = productsById[sel.giftProductId];
        if (giftProduct == null) continue;
        final cartQty = saleState.cartItems[sel.giftProductId]?.quantity ?? 0;
        final alreadyReserved = reservedByGiftProduct[sel.giftProductId] ?? 0;
        final maxByStock = (giftProduct.stock - cartQty - alreadyReserved)
            .clamp(0, 999);
        final appliedQty = sel.giftQty.clamp(0, maxByStock);
        if (appliedQty > 0) {
          reservedByGiftProduct[sel.giftProductId] =
              alreadyReserved + appliedQty;
          appliedSelections[item.productId] = (
            giftProductId: sel.giftProductId,
            giftProductName: giftProduct.name,
            giftQty: appliedQty,
            redemptions: appliedRedemptions,
          );
          loyaltyGifts.add((
            productId: sel.giftProductId,
            productName: giftProduct.name,
            giftQty: appliedQty,
            sourceProductId: item.productId,
            unitsRedeemed: appliedRedemptions * cfg.goal,
            rewardNote: cfg.reward,
          ));
        }
      }
      loyaltyLines = _buildLoyaltyLines(
        saleState: saleState,
        currentAvailableByProduct: beforeMap,
        loyaltyConfigByProduct: loyaltyConfig,
        isPedido: false,
        appliedSelections: appliedSelections,
      );
    }

    if (_status != 'Pedido' && _manualGiftsByProduct.isNotEmpty) {
      final loyaltyByProduct = <int, int>{};
      for (final g in loyaltyGifts) {
        loyaltyByProduct[g.productId] =
            (loyaltyByProduct[g.productId] ?? 0) + g.giftQty;
      }
      for (final entry in _manualGiftsByProduct.entries) {
        final product = productsById[entry.key];
        if (product == null || entry.value <= 0) continue;
        final cartQty = saleState.cartItems[entry.key]?.quantity ?? 0;
        final loyaltyUsed = loyaltyByProduct[entry.key] ?? 0;
        final maxAllowed = (product.stock - cartQty - loyaltyUsed).clamp(
          0,
          999,
        );
        final applied = entry.value.clamp(0, maxAllowed);
        if (applied > 0) {
          loyaltyGifts.add((
            productId: entry.key,
            productName: product.name,
            giftQty: applied,
            sourceProductId: null,
            unitsRedeemed: 0,
            rewardNote: 'Cortesía',
          ));
        }
      }
    }

    setState(() => _isSubmitting = true);
    final clientRaw = _customerController.text.trim();
    final createdSale = await ref
        .read(saleProvider.notifier)
        .completeSale(
          customerId: resolvedCustomer?.id ?? _selectedCustomerId,
          customerName: clientRaw.isEmpty ? 'Cliente general' : clientRaw,
          paymentMethod: _paymentMode == 'Pendiente'
              ? 'Pendiente'
              : _paymentMethod,
          status: _status,
          extraProfit: extraProfit,
          initialPaidAmount: paidNow,
          initialFeeAmount: (_paymentMode != 'Pendiente' && _paymentMethod == 'Tarjeta' && paidNow > 0)
              ? paidNow * (ref.read(settingsProvider).cardFeePercent / 100.0)
              : 0.0,
          notes: _notesController.text.trim().isEmpty
              ? null
              : _notesController.text.trim(),
          loyaltyGifts: loyaltyGifts,
        );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (createdSale != null) {
      final rootContext = Navigator.of(context, rootNavigator: true).context;
      final settings = ref.read(settingsProvider);
      Navigator.pop(context);
      widget.onSaleCompleted();
      if (rootContext.mounted) {
        await SaleTicketReceiptSheet.show(
          context: rootContext,
          sale: createdSale,
          currencyFormatter: widget.currencyFormatter,
          businessName: settings.businessName,
          businessLogoPath: settings.businessLogoPath,
          loyaltyLines: loyaltyLines,
        );
      }
    } else {
      final err =
          ref.read(saleProvider).errorMessage ??
          'No se pudo registrar el cobro.';
      SnackBarFormat().show(context, err, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final saleState = ref.watch(saleProvider);
    final items = saleState.cartItems.values.toList();
    final extraProfit = _extraProfit;
    final total = saleState.totalAmount + extraProfit;
    final abonoAmount = _paymentMode == 'Abono'
        ? (double.tryParse(_abonoController.text.trim()) ?? 0.0)
        : total;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Total a cobrar', style: context.textTheme.bodySmall),
                  Text(
                    widget.currencyFormatter.format(total),
                    style: context.textTheme.headlineSmall?.copyWith(
                      color: context.colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
              Builder(
                builder: (_) {
                  final giftCount = _status == 'Pedido'
                      ? 0
                      : (_totalLoyaltyGifts() + _totalManualGifts());
                  final label = giftCount > 0
                      ? '${saleState.totalItemCount} art. · +$giftCount regalo${giftCount == 1 ? "" : "s"}'
                      : '${saleState.totalItemCount} artículos';
                  return Text(label, style: context.textTheme.labelMedium);
                },
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 110),
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: items.length,
              separatorBuilder: (_, _) =>
                  Divider(height: 10, color: AppColor.divider(context)),
              itemBuilder: (ctx, i) {
                final item = items[i];
                final missing = item.quantity - item.maxStock;
                return Row(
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
                            style: ctx.textTheme.bodySmall?.copyWith(
                              color: ctx.colorScheme.onSurface,
                            ),
                          ),
                          if (missing > 0)
                            Text(
                              item.maxStock <= 0
                                  ? 'Sin stock'
                                  : 'Faltan $missing',
                              style: ctx.textTheme.labelSmall?.copyWith(
                                color: AppColor.orderDot(ctx),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Text(
                      widget.currencyFormatter.format(item.regularSubtotal),
                      style: ctx.textTheme.labelMedium?.copyWith(
                        color: ctx.colorScheme.onSurface,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          if (saleState.appliedCombos.isNotEmpty ||
              saleState.appliedBundles.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Divider(height: 10, color: AppColor.divider(context)),
            for (final combo in saleState.appliedCombos)
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        '${combo.count > 1 ? "${combo.count}× " : ""}Combo ${combo.name}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.textTheme.bodySmall?.copyWith(
                          color: context.colorScheme.primary,
                        ),
                      ),
                    ),
                    Text(
                      '-${widget.currencyFormatter.format(combo.savings)}',
                      style: context.textTheme.labelMedium?.copyWith(
                        color: context.colorScheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
            for (final bundle in saleState.appliedBundles)
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        '${bundle.count > 1 ? "${bundle.count}× " : ""}Paquete ${bundle.productName}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.textTheme.bodySmall?.copyWith(
                          color: context.colorScheme.primary,
                        ),
                      ),
                    ),
                    Text(
                      '-${widget.currencyFormatter.format(bundle.savings)}',
                      style: context.textTheme.labelMedium?.copyWith(
                        color: context.colorScheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
          ],
          if (saleState.discountAmount > 0) ...[
            const SizedBox(height: AppSpacing.xs),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Descuento del evento (-${saleState.eventDiscountPercent.toStringAsFixed(saleState.eventDiscountPercent % 1 == 0 ? 0 : 1)}%)',
                  style: context.textTheme.bodySmall?.copyWith(
                    color: context.colorScheme.primary,
                  ),
                ),
                Text(
                  '-${widget.currencyFormatter.format(saleState.discountAmount)}',
                  style: context.textTheme.labelMedium?.copyWith(
                    color: context.colorScheme.primary,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Text(
            _requiresCustomer ? 'Cliente *' : 'Cliente (opcional)',
            style: context.textTheme.labelMedium,
          ),
          const SizedBox(height: AppSpacing.xxs),
          Builder(
            builder: (context) {
              final customers = ref.watch(customerProvider);
              final typed = _customerController.text.trim();
              final query = typed.toLowerCase();
              final matches = query.isEmpty
                  ? customers
                  : customers
                        .where(
                          (c) =>
                              c.name.toLowerCase().contains(query) ||
                              (c.phone ?? '').contains(query),
                        )
                        .toList();
              final exactExists =
                  typed.isEmpty ||
                  customers.any((c) => c.name.trim().toLowerCase() == query);
              final showSuggestions =
                  _customerFocusNode.hasFocus &&
                  (matches.isNotEmpty || !exactExists);

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFieldFormat(
                    controller: _customerController,
                    focusNode: _customerFocusNode,
                    decoration: InputDecoration(
                      hintText: _requiresCustomer
                          ? 'Nombre del cliente'
                          : 'Cliente general',
                      prefixIcon: const Padding(
                        padding: EdgeInsets.all(12),
                        child: AppIcon(AppIcons.user, size: 18),
                      ),
                      suffixIcon: typed.isNotEmpty
                          ? IconButton(
                              tooltip: 'Limpiar cliente',
                              icon: AppIcon(
                                AppIcons.close,
                                size: 16,
                                color: context.colorScheme.onSurfaceVariant,
                              ),
                              onPressed: () => setState(() {
                                _customerController.clear();
                                _selectedCustomerId = null;
                              }),
                            )
                          : null,
                    ),
                    onChanged: (_) =>
                        setState(() => _selectedCustomerId = null),
                    validator: (val) => _requiresCustomer
                        ? AppValidators.requiredText(val, 'Indica el cliente')
                        : null,
                  ),
                  if (showSuggestions) ...[
                    const SizedBox(height: AppSpacing.xxs),
                    Container(
                      constraints: const BoxConstraints(maxHeight: 176),
                      decoration: BoxDecoration(
                        color: AppColor.tonalBg(context),
                        borderRadius: AppSpacing.borderSmall,
                        border: Border.all(
                          color: AppColor.tonalBorder(context),
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: ListView(
                        shrinkWrap: true,
                        padding: EdgeInsets.zero,
                        children: [
                          if (!exactExists)
                            InkWell(
                              onTap: () async {
                                final created = await ref
                                    .read(customerProvider.notifier)
                                    .createCustomer(name: typed);
                                if (created != null && context.mounted) {
                                  setState(
                                    () => _selectedCustomerId = created.id,
                                  );
                                  _customerFocusNode.unfocus();
                                  SnackBarFormat().show(
                                    context,
                                    'Cliente "${created.name}" guardado.',
                                  );
                                }
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm,
                                  vertical: 10,
                                ),
                                child: Text(
                                  '+ Guardar "$typed" como frecuente',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: context.textTheme.labelMedium
                                      ?.copyWith(
                                        color: context.colorScheme.primary,
                                      ),
                                ),
                              ),
                            ),
                          for (final c in matches)
                            InkWell(
                              onTap: () {
                                setState(() {
                                  _customerController.text = c.name;
                                  _selectedCustomerId = c.id;
                                });
                                _customerFocusNode.unfocus();
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm,
                                  vertical: 10,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        c.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: context.textTheme.bodyMedium,
                                      ),
                                    ),
                                    if (c.phone?.isNotEmpty == true)
                                      Text(
                                        c.phone!,
                                        style: context.textTheme.bodySmall,
                                      ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
          const SizedBox(height: AppSpacing.md),
          Text('Entrega', style: context.textTheme.labelMedium),
          const SizedBox(height: AppSpacing.xs),
          if (saleState.cartHasOutOfStock) ...[
            Row(
              children: [
                StatusIndicator(
                  label: 'Pedido',
                  dotColor: AppColor.orderDot(context),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    'Supera el stock disponible. No se descontará inventario hasta entregarlo.',
                    style: context.textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ] else
            Row(
              children: [
                Expanded(
                  child: _OptionCard(
                    selected: _status == 'Entregado',
                    onTap: () => setState(() => _status = 'Entregado'),
                    child: StatusIndicator(
                      label: 'Entregado',
                      dotColor: AppColor.activeDot(context),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: _OptionCard(
                    selected: _status == 'Apartado',
                    onTap: () => setState(() => _status = 'Apartado'),
                    child: StatusIndicator(
                      label: 'Apartado',
                      dotColor: AppColor.pendingDot(context),
                    ),
                  ),
                ),
              ],
            ),
          const SizedBox(height: AppSpacing.md),
          Text('Pago', style: context.textTheme.labelMedium),
          const SizedBox(height: AppSpacing.xs),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'Contado', label: Text('Contado')),
              ButtonSegment(value: 'Abono', label: Text('Abono')),
              ButtonSegment(value: 'Pendiente', label: Text('Pendiente')),
            ],
            selected: {_paymentMode},
            showSelectedIcon: false,
            onSelectionChanged: (val) =>
                setState(() => _paymentMode = val.first),
          ),
          if (_paymentMode == 'Abono') ...[
            const SizedBox(height: AppSpacing.sm),
            Text('Monto que deja hoy *', style: context.textTheme.labelMedium),
            const SizedBox(height: AppSpacing.xxs),
            TextFieldFormat(
              controller: _abonoController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                hintText: 'Ej: 50.00',
                prefixIcon: Padding(
                  padding: EdgeInsets.all(12),
                  child: AppIcon(AppIcons.dollar, size: 18),
                ),
              ),
              onChanged: (_) => setState(() {}),
              validator: (val) {
                final err = AppValidators.positiveNumber(
                  val,
                  requiredMessage: 'Mayor a 0',
                  message: 'Mayor a 0',
                );
                if (err != null) return err;
                return double.parse(val!.trim()) >= total
                    ? 'Si paga todo, usa "Contado"'
                    : null;
              },
            ),
            if (abonoAmount > 0 && abonoAmount < total)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Saldo pendiente: ${widget.currencyFormatter.format(total - abonoAmount)}',
                  style: context.textTheme.labelSmall?.copyWith(
                    color: context.colorScheme.error,
                  ),
                ),
              ),
          ],
          if (_paymentMode != 'Pendiente') ...[
            const SizedBox(height: AppSpacing.md),
            Text('Método de pago', style: context.textTheme.labelMedium),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              children: ['Efectivo', 'Tarjeta', 'Transferencia'].map((method) {
                final selected = _paymentMethod == method;
                return AppChoiceChip(
                  label: Text(method),
                  selected: selected,
                  showCheckmark: false,
                  selectedColor: context.colorScheme.onSurface,
                  labelStyle: TextStyle(
                    color: selected
                        ? context.colorScheme.surface
                        : context.colorScheme.onSurface,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                  backgroundColor: AppColor.tonalBg(context),
                  side: BorderSide(color: AppColor.tonalBorder(context)),
                  onSelected: (val) {
                    if (val) setState(() => _paymentMethod = method);
                  },
                );
              }).toList(),
            ),
            if (_paymentMethod == 'Efectivo') ...[
              const SizedBox(height: AppSpacing.sm),
              CashChangeCalculator(
                total: abonoAmount,
                controller: _cashReceivedController,
                currencyFormatter: widget.currencyFormatter,
              ),
            ] else if (_paymentMethod == 'Transferencia') ...[
              const SizedBox(height: AppSpacing.sm),
              TransferInfoCard(amount: abonoAmount),
            ] else if (_paymentMethod == 'Tarjeta') ...[
              const SizedBox(height: AppSpacing.sm),
              Builder(
                builder: (_) {
                  final feePct = ref.watch(settingsProvider).cardFeePercent;
                  final feeAmount = feePct > 0 ? abonoAmount * (feePct / 100.0) : 0.0;
                  final netReceive = (abonoAmount - feeAmount).clamp(0.0, double.infinity);
                  return Container(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: AppColor.tonalBg(context),
                      borderRadius: AppSpacing.borderSmall,
                      border: Border.all(color: AppColor.tonalBorder(context)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Cobrar en terminal', style: context.textTheme.bodySmall),
                            Text(widget.currencyFormatter.format(abonoAmount), style: context.textTheme.labelLarge),
                          ],
                        ),
                        if (feePct > 0) ...[
                          const SizedBox(height: 2),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Comisión (${feePct % 1 == 0 ? feePct.toInt() : feePct}%)',
                                style: context.textTheme.bodySmall,
                              ),
                              Text(
                                '-${widget.currencyFormatter.format(feeAmount)} · Recibes ${widget.currencyFormatter.format(netReceive)}',
                                style: context.textTheme.labelSmall?.copyWith(color: context.colorScheme.primary),
                              ),
                            ],
                          ),
                        ] else ...[
                          const SizedBox(height: 2),
                          Text(
                            'Puedes configurar tu % de comisión de terminal en Ajustes.',
                            style: context.textTheme.labelSmall?.copyWith(color: context.colorScheme.onSurfaceVariant),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ],
          ],
          const SizedBox(height: AppSpacing.md),
          Builder(
            builder: (ctx) {
              final resolved = _resolvedCustomer(ref.watch(customerProvider));
              final productsById = ref.watch(productProvider).productsById;
              final loyaltyConfig = <int, ({int goal, String? reward})>{
                for (final item in saleState.cartItems.values)
                  if ((productsById[item.productId]?.loyaltyGoal ?? 0) >= 2)
                    item.productId: (
                      goal: productsById[item.productId]!.loyaltyGoal!,
                      reward: productsById[item.productId]!.loyaltyReward,
                    ),
              };
              if (resolved == null ||
                  loyaltyConfig.isEmpty ||
                  _status == 'Pedido') {
                return const SizedBox.shrink();
              }
              return FutureBuilder<List<CustomerLoyaltyProgress>>(
                future: ref
                    .read(customerProvider.notifier)
                    .getCustomerLoyalty(resolved),
                builder: (_, snap) {
                  if (!snap.hasData) return const SizedBox.shrink();
                  final beforeMap = {
                    for (final c in snap.data!) c.productId: c.availableUnits,
                  };
                  final lines = _buildLoyaltyLines(
                    saleState: saleState,
                    currentAvailableByProduct: beforeMap,
                    loyaltyConfigByProduct: loyaltyConfig,
                    isPedido: false,
                  );
                  if (lines.isEmpty) return const SizedBox.shrink();
                  return Container(
                    margin: const EdgeInsets.only(bottom: AppSpacing.md),
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: AppColor.navActiveBg(ctx),
                      borderRadius: AppSpacing.borderSmall,
                      border: Border.all(color: AppColor.navActiveBorder(ctx)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Lealtad · ${resolved.name}',
                          style: ctx.textTheme.labelMedium?.copyWith(
                            color: ctx.colorScheme.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        for (final item in saleState.cartItems.values)
                          if (loyaltyConfig.containsKey(item.productId))
                            Builder(
                              builder: (_) {
                                final cfg = loyaltyConfig[item.productId]!;
                                final before = beforeMap[item.productId] ?? 0;
                                final totalStamps = before + item.quantity;
                                final maxRedemptions = totalStamps ~/ cfg.goal;
                                final sel = maxRedemptions > 0
                                    ? _loyaltySelections[item.productId]
                                    : null;
                                final usedRedemptions = sel != null
                                    ? sel.redemptions.clamp(1, maxRedemptions)
                                    : 0;
                                final remaining =
                                    (totalStamps - (usedRedemptions * cfg.goal))
                                        .clamp(0, 99999);
                                final giftMaxStock = sel != null
                                    ? _remainingStockForManualGift(
                                        sel.giftProductId,
                                        excludeLoyaltySourceId: item.productId,
                                      )
                                    : 0;
                                final statusText = sel != null
                                    ? '${item.productName} · Usa ${usedRedemptions * cfg.goal} sellos → quedan $remaining de ${cfg.goal}'
                                    : (maxRedemptions > 0
                                          ? '${item.productName} · $totalStamps de ${cfg.goal} sellos ($maxRedemptions ${maxRedemptions == 1 ? "canje disponible" : "canjes disponibles"})'
                                          : '${item.productName} · Acumulará $totalStamps de ${cfg.goal} sellos');
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 6),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              statusText,
                                              style: ctx.textTheme.bodySmall
                                                  ?.copyWith(
                                                    color: ctx
                                                        .colorScheme
                                                        .onSurface,
                                                  ),
                                            ),
                                          ),
                                          if (maxRedemptions > 0 && sel == null)
                                            TextButton(
                                              style: TextButton.styleFrom(
                                                visualDensity:
                                                    VisualDensity.compact,
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 4,
                                                    ),
                                              ),
                                              onPressed: () => _pickLoyaltyGift(
                                                item.productId,
                                              ),
                                              child: const Text('Canjear'),
                                            ),
                                        ],
                                      ),
                                      if (sel != null) ...[
                                        if (maxRedemptions > 1)
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  'Canjes a usar (máx. $maxRedemptions)',
                                                  style:
                                                      ctx.textTheme.labelSmall,
                                                ),
                                              ),
                                              IconButton(
                                                visualDensity:
                                                    VisualDensity.compact,
                                                icon: const AppIcon(
                                                  AppIcons.minus,
                                                  size: 15,
                                                ),
                                                onPressed: usedRedemptions <= 1
                                                    ? null
                                                    : () => setState(() {
                                                        _loyaltySelections[item
                                                            .productId] = (
                                                          giftProductId:
                                                              sel.giftProductId,
                                                          giftProductName: sel
                                                              .giftProductName,
                                                          giftQty: sel.giftQty,
                                                          redemptions:
                                                              usedRedemptions -
                                                              1,
                                                        );
                                                      }),
                                              ),
                                              Text(
                                                '$usedRedemptions',
                                                style:
                                                    ctx.textTheme.labelMedium,
                                              ),
                                              IconButton(
                                                visualDensity:
                                                    VisualDensity.compact,
                                                icon: const AppIcon(
                                                  AppIcons.plus,
                                                  size: 15,
                                                ),
                                                onPressed:
                                                    usedRedemptions >=
                                                        maxRedemptions
                                                    ? null
                                                    : () => setState(() {
                                                        _loyaltySelections[item
                                                            .productId] = (
                                                          giftProductId:
                                                              sel.giftProductId,
                                                          giftProductName: sel
                                                              .giftProductName,
                                                          giftQty: sel.giftQty,
                                                          redemptions:
                                                              usedRedemptions +
                                                              1,
                                                        );
                                                      }),
                                              ),
                                            ],
                                          ),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                '${sel.giftProductName} (Regalo) · \$0.00',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: ctx.textTheme.labelSmall
                                                    ?.copyWith(
                                                      color: ctx
                                                          .colorScheme
                                                          .primary,
                                                    ),
                                              ),
                                            ),
                                            IconButton(
                                              visualDensity:
                                                  VisualDensity.compact,
                                              icon: AppIcon(
                                                AppIcons.minus,
                                                size: 15,
                                                color: ctx.colorScheme.error,
                                              ),
                                              onPressed: () => setState(() {
                                                if (sel.giftQty <= 1) {
                                                  _loyaltySelections.remove(
                                                    item.productId,
                                                  );
                                                } else {
                                                  _loyaltySelections[item
                                                      .productId] = (
                                                    giftProductId:
                                                        sel.giftProductId,
                                                    giftProductName:
                                                        sel.giftProductName,
                                                    giftQty: sel.giftQty - 1,
                                                    redemptions:
                                                        usedRedemptions,
                                                  );
                                                }
                                              }),
                                            ),
                                            Text(
                                              '${sel.giftQty}',
                                              style: ctx.textTheme.labelMedium,
                                            ),
                                            IconButton(
                                              visualDensity:
                                                  VisualDensity.compact,
                                              icon: AppIcon(
                                                AppIcons.plus,
                                                size: 15,
                                                color:
                                                    sel.giftQty >= giftMaxStock
                                                    ? ctx
                                                          .colorScheme
                                                          .onSurfaceVariant
                                                          .withValues(
                                                            alpha: 0.4,
                                                          )
                                                    : ctx.colorScheme.onSurface,
                                              ),
                                              onPressed:
                                                  sel.giftQty >= giftMaxStock
                                                  ? null
                                                  : () => setState(() {
                                                      _loyaltySelections[item
                                                          .productId] = (
                                                        giftProductId:
                                                            sel.giftProductId,
                                                        giftProductName:
                                                            sel.giftProductName,
                                                        giftQty:
                                                            sel.giftQty + 1,
                                                        redemptions:
                                                            usedRedemptions,
                                                      );
                                                    }),
                                            ),
                                            IconButton(
                                              tooltip: 'Cambiar regalo',
                                              visualDensity:
                                                  VisualDensity.compact,
                                              icon: const AppIcon(
                                                AppIcons.edit,
                                                size: 15,
                                              ),
                                              onPressed: () => _pickLoyaltyGift(
                                                item.productId,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ],
                                  ),
                                );
                              },
                            ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
          InkWell(
            borderRadius: AppSpacing.borderSmall,
            onTap: () => setState(() => _showMoreOptions = !_showMoreOptions),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Más opciones',
                          style: context.textTheme.titleSmall?.copyWith(
                            color: context.colorScheme.primary,
                          ),
                        ),
                        if (!_showMoreOptions &&
                            _moreOptionsSummary().isNotEmpty)
                          Text(
                            _moreOptionsSummary(),
                            style: context.textTheme.bodySmall,
                          ),
                      ],
                    ),
                  ),
                  AppIcon(
                    _showMoreOptions
                        ? AppIcons.chevronUp
                        : AppIcons.chevronDown,
                    size: 18,
                    color: context.colorScheme.primary,
                  ),
                ],
              ),
            ),
          ),
          if (_showMoreOptions) ...[
            if (_status != 'Pedido') ...[
              const SizedBox(height: AppSpacing.xs),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Regalo / cortesía',
                    style: context.textTheme.labelMedium,
                  ),
                  TextButton(
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: _pickManualGift,
                    child: const Text('+ Agregar'),
                  ),
                ],
              ),
              Builder(
                builder: (_) {
                  final productsById = ref.watch(productProvider).productsById;
                  final entries = _manualGiftsByProduct.entries
                      .where(
                        (e) => e.value > 0 && productsById.containsKey(e.key),
                      )
                      .toList();
                  if (entries.isEmpty) {
                    return Text(
                      'Opcional · Se descuenta del stock con costo \$0.00.',
                      style: context.textTheme.bodySmall,
                    );
                  }
                  return Column(
                    children: [
                      for (final entry in entries)
                        Builder(
                          builder: (_) {
                            final product = productsById[entry.key]!;
                            final maxAllowed = _remainingStockForManualGift(
                              entry.key,
                              excludeManual: true,
                            );
                            final qty = entry.value.clamp(
                              1,
                              maxAllowed > 0 ? maxAllowed : entry.value,
                            );
                            return Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${product.name} (Regalo)',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: context.textTheme.bodySmall
                                        ?.copyWith(
                                          color: context.colorScheme.onSurface,
                                        ),
                                  ),
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  icon: AppIcon(
                                    AppIcons.minus,
                                    size: 16,
                                    color: context.colorScheme.error,
                                  ),
                                  onPressed: () => setState(() {
                                    if (qty <= 1) {
                                      _manualGiftsByProduct.remove(entry.key);
                                    } else {
                                      _manualGiftsByProduct[entry.key] =
                                          qty - 1;
                                    }
                                  }),
                                ),
                                Text(
                                  '$qty',
                                  style: context.textTheme.labelLarge,
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  icon: AppIcon(
                                    AppIcons.plus,
                                    size: 16,
                                    color: qty >= maxAllowed
                                        ? context.colorScheme.onSurfaceVariant
                                              .withValues(alpha: 0.4)
                                        : context.colorScheme.onSurface,
                                  ),
                                  onPressed: qty >= maxAllowed
                                      ? null
                                      : () => setState(
                                          () =>
                                              _manualGiftsByProduct[entry.key] =
                                                  qty + 1,
                                        ),
                                ),
                              ],
                            );
                          },
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            Text(
              'Ganancia extra (opcional)',
              style: context.textTheme.labelMedium,
            ),
            Text(
              'Se suma al total; en el recibo del cliente se integra al precio.',
              style: context.textTheme.bodySmall,
            ),
            const SizedBox(height: AppSpacing.xxs),
            TextFieldFormat(
              controller: _extraProfitController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                hintText: 'Ej: 30.00',
                prefixIcon: Padding(
                  padding: EdgeInsets.all(12),
                  child: AppIcon(AppIcons.dollar, size: 18),
                ),
              ),
              onChanged: (_) => setState(() {}),
              validator: (val) => AppValidators.nonNegativeNumber(
                val,
                message: 'No puede ser negativo',
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text('Nota (opcional)', style: context.textTheme.labelMedium),
            const SizedBox(height: AppSpacing.xxs),
            TextFieldFormat(
              controller: _notesController,
              decoration: const InputDecoration(
                hintText: 'Ej: Para llevar',
                prefixIcon: Padding(
                  padding: EdgeInsets.all(12),
                  child: AppIcon(AppIcons.note, size: 18),
                ),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          ButtonFormat(
            label: saleState.cartHasOutOfStock
                ? 'Registrar pedido'
                : (_paymentMode == 'Pendiente'
                      ? 'Registrar pendiente'
                      : 'Completar cobro'),
            icon: AppIcon(
              AppIcons.check,
              size: 18,
              color: context.colorScheme.surface,
            ),
            isLoading: _isSubmitting,
            isExpanded: true,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}

class _OptionCard extends StatelessWidget {
  final bool selected;
  final VoidCallback onTap;
  final Widget child;

  const _OptionCard({
    required this.selected,
    required this.onTap,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: AppSpacing.borderSmall,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        decoration: BoxDecoration(
          color: selected
              ? AppColor.navActiveBg(context)
              : AppColor.tonalBg(context),
          borderRadius: AppSpacing.borderSmall,
          border: Border.all(
            color: selected
                ? AppColor.navActiveBorder(context)
                : AppColor.tonalBorder(context),
          ),
        ),
        child: Center(child: child),
      ),
    );
  }
}
