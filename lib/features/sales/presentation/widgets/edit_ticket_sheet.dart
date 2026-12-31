import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/app_validators.dart';
import '../../../../core/widgets/app_icon.dart';
import '../../../../core/widgets/controls/button_format.dart';
import '../../../../core/widgets/controls/text_field_format.dart';
import '../../../../core/widgets/display/status_indicator.dart';
import '../../../../core/widgets/overlays/bottom_sheet_format.dart';
import '../../../../core/widgets/overlays/snack_bar_format.dart';
import '../../../products/presentation/providers/product_riverpod.dart';
import '../../../products/presentation/widgets/product_picker_sheet.dart';
import '../../domain/entities/cart_item.dart';
import '../../domain/entities/sale.dart';
import '../providers/sale_riverpod.dart';

// Hoja glass para editar una venta completa (productos, cantidades, cliente, estado y nota)
class EditTicketSheet {
  static Future<void> show({
    required BuildContext context,
    required Sale sale,
    required NumberFormat currencyFormatter,
    required Future<void> Function() onSaved,
  }) {
    return BottomSheetFormat.show(
      context: context,
      title: 'Editar venta',
      subtitle: sale.id != null ? 'Ticket #${sale.id.toString().padLeft(4, '0')}' : null,
      builder: (_) => _EditTicketBody(sale: sale, currencyFormatter: currencyFormatter, onSaved: onSaved),
    );
  }
}

class _EditTicketBody extends ConsumerStatefulWidget {
  final Sale sale;
  final NumberFormat currencyFormatter;
  final Future<void> Function() onSaved;

  const _EditTicketBody({required this.sale, required this.currencyFormatter, required this.onSaved});

  @override
  ConsumerState<_EditTicketBody> createState() => _EditTicketBodyState();
}

class _EditTicketBodyState extends ConsumerState<_EditTicketBody> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _customerController;
  late final TextEditingController _notesController;
  late final TextEditingController _extraProfitController;
  late String _status;
  late final Map<int, CartItem> _items;
  late final Map<int, CartItem> _giftItems;
  late final Map<int, int> _originalQty;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final s = widget.sale;
    _customerController = TextEditingController(text: s.customerName ?? '');
    _notesController = TextEditingController(text: s.notes ?? '');
    _extraProfitController = TextEditingController(
      text: s.extraProfit > 0 ? s.extraProfit.toStringAsFixed(s.extraProfit % 1 == 0 ? 0 : 2) : '',
    );
    _status = s.status;
    _originalQty = {};
    for (final i in s.items) {
      _originalQty[i.productId] = (_originalQty[i.productId] ?? 0) + i.quantity;
    }
    final productsById = ref.read(productProvider).productsById;
    _items = {};
    _giftItems = {};
    for (final i in s.items) {
      final maxStock = (productsById[i.productId]?.stock ?? 0) + (_originalQty[i.productId] ?? 0);
      final target = i.unitPrice <= 0 ? _giftItems : _items;
      final existing = target[i.productId];
      target[i.productId] = CartItem(
        productId: i.productId,
        productName: existing?.productName ?? i.productName,
        unitPrice: i.unitPrice,
        maxStock: maxStock,
        quantity: (existing?.quantity ?? 0) + i.quantity,
        bundleQuantity: i.unitPrice > 0 ? productsById[i.productId]?.bundleQuantity : null,
        bundlePrice: i.unitPrice > 0 ? productsById[i.productId]?.bundlePrice : null,
      );
    }
  }

  int _maxTotalFor(int productId) => (ref.read(productProvider).productsById[productId]?.stock ?? 0) + (_originalQty[productId] ?? 0);

  int _usedQty(int productId) => (_items[productId]?.quantity ?? 0) + (_giftItems[productId]?.quantity ?? 0);

  @override
  void dispose() {
    _customerController.dispose();
    _notesController.dispose();
    _extraProfitController.dispose();
    super.dispose();
  }

  double get _extraProfit {
    final parsed = double.tryParse(_extraProfitController.text.trim()) ?? 0.0;
    return parsed > 0 ? parsed : 0.0;
  }

  Future<void> _addProductPicker() async {
    final productsById = ref.read(productProvider).productsById;
    final available = productsById.values
        .where((p) => p.id != null && !_items.containsKey(p.id) && (_maxTotalFor(p.id!) - _usedQty(p.id!)) > 0)
        .toList();
    if (available.isEmpty) {
      SnackBarFormat().show(context, 'No hay más productos disponibles para agregar.');
      return;
    }
    final picked = await ProductPickerSheet.show(
      context: context,
      title: 'Agregar producto a la venta',
      products: available,
      subtitleBuilder: (p) =>
          '${widget.currencyFormatter.format(p.salePrice)} · Stock: ${_maxTotalFor(p.id!) - _usedQty(p.id!)}',
    );
    if (picked?.id == null || !mounted) return;
    setState(() {
      _items[picked!.id!] = CartItem(
        productId: picked.id!,
        productName: picked.name,
        unitPrice: picked.salePrice,
        maxStock: _maxTotalFor(picked.id!),
        quantity: 1,
        bundleQuantity: picked.bundleQuantity,
        bundlePrice: picked.bundlePrice,
      );
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || widget.sale.id == null) return;
    if (_items.isEmpty && _giftItems.isEmpty) {
      SnackBarFormat().show(context, 'La venta debe tener al menos un producto.', isError: true);
      return;
    }

    final saleState = ref.read(saleProvider);
    final eval = evaluateCartCombos(_items, saleState.activeCombos);
    final eventPct = saleState.selectedEvent?.discountPercent ?? 0.0;
    final eventDiscount = eventPct > 0 ? eval.finalSubtotal * (eventPct / 100.0) : 0.0;
    final extraProfit = _extraProfit;
    final newTotal = (eval.finalSubtotal - eventDiscount + extraProfit).clamp(0.0, double.infinity);
    final summary = buildDiscountSummary(
      appliedCombos: eval.appliedCombos,
      appliedBundles: eval.appliedBundles,
      eventDiscountPercent: eventPct,
      eventDiscountAmount: eventDiscount,
    );

    setState(() => _isSaving = true);
    final client = _customerController.text.trim();
    final notes = _notesController.text.trim();
    final ok = await ref.read(saleProvider.notifier).updateFullSale(
          saleId: widget.sale.id!,
          customerName: client.isEmpty ? 'Cliente general' : client,
          status: _status,
          paymentMethod: widget.sale.paymentMethod,
          notes: notes.isEmpty ? null : notes,
          totalAmount: newTotal,
          discountAmount: eval.comboSavings + eval.bundleSavings + eventDiscount,
          discountSummary: summary,
          extraProfit: extraProfit,
          items: [..._items.values, ..._giftItems.values],
        );

    if (!mounted) return;
    setState(() => _isSaving = false);
    if (ok) {
      Navigator.pop(context);
      await widget.onSaved();
    } else {
      SnackBarFormat().show(context, ref.read(saleProvider).errorMessage ?? 'No se pudo actualizar la venta.', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final saleState = ref.watch(saleProvider);
    final eval = evaluateCartCombos(_items, saleState.activeCombos);
    final eventPct = saleState.selectedEvent?.discountPercent ?? 0.0;
    final eventDiscount = eventPct > 0 ? eval.finalSubtotal * (eventPct / 100.0) : 0.0;
    final newTotal = (eval.finalSubtotal - eventDiscount + _extraProfit).clamp(0.0, double.infinity);
    final alreadyPaid = widget.sale.totalPaid;
    final refundDiff = alreadyPaid > newTotal ? alreadyPaid - newTotal : 0.0;
    final requiresCustomer = _status == 'Apartado' || widget.sale.isPendingPayment;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(requiresCustomer ? 'Cliente *' : 'Cliente (opcional)', style: context.textTheme.labelMedium),
          const SizedBox(height: AppSpacing.xxs),
          TextFieldFormat(
            controller: _customerController,
            decoration: const InputDecoration(
              hintText: 'Cliente general',
              prefixIcon: Padding(padding: EdgeInsets.all(12), child: AppIcon(AppIcons.user, size: 18)),
            ),
            validator: (val) => requiresCustomer ? AppValidators.requiredText(val, 'Indica el cliente') : null,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text('Entrega', style: context.textTheme.labelMedium),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              Expanded(
                child: InkWell(
                  borderRadius: AppSpacing.borderSmall,
                  onTap: () => setState(() => _status = 'Entregado'),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: _status == 'Entregado' ? AppColor.navActiveBg(context) : AppColor.tonalBg(context),
                      borderRadius: AppSpacing.borderSmall,
                      border: Border.all(
                        color: _status == 'Entregado' ? AppColor.navActiveBorder(context) : AppColor.tonalBorder(context),
                      ),
                    ),
                    child: Center(child: StatusIndicator(label: 'Entregado', dotColor: AppColor.activeDot(context))),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: InkWell(
                  borderRadius: AppSpacing.borderSmall,
                  onTap: () => setState(() => _status = 'Apartado'),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: _status == 'Apartado' ? AppColor.navActiveBg(context) : AppColor.tonalBg(context),
                      borderRadius: AppSpacing.borderSmall,
                      border: Border.all(
                        color: _status == 'Apartado' ? AppColor.navActiveBorder(context) : AppColor.tonalBorder(context),
                      ),
                    ),
                    child: Center(child: StatusIndicator(label: 'Apartado', dotColor: AppColor.pendingDot(context))),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text('Productos de la venta', style: context.textTheme.labelMedium),
          const SizedBox(height: AppSpacing.xxs),
          for (final entry in _items.entries) ...[
            Builder(builder: (_) {
              final item = entry.value;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.productName, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.textTheme.bodyMedium),
                          Text(widget.currencyFormatter.format(item.regularSubtotal), style: context.textTheme.bodySmall),
                        ],
                      ),
                    ),
                    IconButton(
                      key: ValueKey('edit_minus_${item.productId}'),
                      visualDensity: VisualDensity.compact,
                      icon: AppIcon(AppIcons.minus, size: 17, color: context.colorScheme.error),
                      onPressed: () => setState(() {
                        if (item.quantity <= 1) {
                          _items.remove(entry.key);
                        } else {
                          _items[entry.key] = item.copyWith(quantity: item.quantity - 1);
                        }
                      }),
                    ),
                    Text('${item.quantity}', style: context.textTheme.titleSmall),
                    IconButton(
                      key: ValueKey('edit_plus_${item.productId}'),
                      visualDensity: VisualDensity.compact,
                      icon: AppIcon(
                        AppIcons.plus,
                        size: 18,
                        color: _usedQty(item.productId) >= _maxTotalFor(item.productId)
                            ? context.colorScheme.onSurfaceVariant.withValues(alpha: 0.4)
                            : context.colorScheme.onSurface,
                      ),
                      onPressed: () {
                        final maxAllowed = _maxTotalFor(item.productId);
                        if (_usedQty(item.productId) >= maxAllowed) {
                          SnackBarFormat().show(context, 'Stock máximo disponible: $maxAllowed.', isError: true);
                          return;
                        }
                        setState(() => _items[entry.key] = item.copyWith(quantity: item.quantity + 1));
                      },
                    ),
                  ],
                ),
              );
            }),
            Divider(height: 1, color: AppColor.divider(context)),
          ],
          if (_giftItems.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text('Regalos / cortesías', style: context.textTheme.labelMedium),
            const SizedBox(height: AppSpacing.xxs),
            for (final entry in _giftItems.entries) ...[
              Builder(builder: (_) {
                final gift = entry.value;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(gift.productName, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.textTheme.bodyMedium),
                            Text(widget.currencyFormatter.format(0), style: context.textTheme.bodySmall),
                          ],
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: AppIcon(AppIcons.minus, size: 17, color: context.colorScheme.error),
                        onPressed: () => setState(() {
                          if (gift.quantity <= 1) {
                            _giftItems.remove(entry.key);
                          } else {
                            _giftItems[entry.key] = gift.copyWith(quantity: gift.quantity - 1);
                          }
                        }),
                      ),
                      Text('${gift.quantity}', style: context.textTheme.titleSmall),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: AppIcon(
                          AppIcons.plus,
                          size: 18,
                          color: _usedQty(gift.productId) >= _maxTotalFor(gift.productId)
                              ? context.colorScheme.onSurfaceVariant.withValues(alpha: 0.4)
                              : context.colorScheme.onSurface,
                        ),
                        onPressed: () {
                          final maxAllowed = _maxTotalFor(gift.productId);
                          if (_usedQty(gift.productId) >= maxAllowed) {
                            SnackBarFormat().show(context, 'Stock máximo disponible: $maxAllowed.', isError: true);
                            return;
                          }
                          setState(() => _giftItems[entry.key] = gift.copyWith(quantity: gift.quantity + 1));
                        },
                      ),
                    ],
                  ),
                );
              }),
              Divider(height: 1, color: AppColor.divider(context)),
            ],
          ],
          const SizedBox(height: AppSpacing.xs),
          ButtonFormat(
            label: 'Agregar producto',
            variant: ButtonFormatVariant.secondary,
            icon: AppIcon(AppIcons.add, size: 17, color: context.colorScheme.onSurface),
            onPressed: _addProductPicker,
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Nuevo total', style: context.textTheme.titleSmall),
              Text(widget.currencyFormatter.format(newTotal), style: context.textTheme.titleMedium),
            ],
          ),
          if (refundDiff > 0)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Se ajustará el pago registrado a ${widget.currencyFormatter.format(newTotal)} · diferencia a devolver: ${widget.currencyFormatter.format(refundDiff)}',
                style: context.textTheme.bodySmall?.copyWith(color: context.colorScheme.error),
              ),
            ),
          const SizedBox(height: AppSpacing.md),
          Text('Ganancia extra (opcional)', style: context.textTheme.labelMedium),
          const SizedBox(height: AppSpacing.xxs),
          TextFieldFormat(
            controller: _extraProfitController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              hintText: 'Ej: 30.00',
              prefixIcon: Padding(padding: EdgeInsets.all(12), child: AppIcon(AppIcons.dollar, size: 18)),
            ),
            onChanged: (_) => setState(() {}),
            validator: (val) => AppValidators.nonNegativeNumber(val, message: 'No puede ser negativo'),
          ),
          const SizedBox(height: AppSpacing.md),
          Text('Nota (opcional)', style: context.textTheme.labelMedium),
          const SizedBox(height: AppSpacing.xxs),
          TextFieldFormat(
            controller: _notesController,
            decoration: const InputDecoration(
              hintText: 'Ej: Sin cebolla',
              prefixIcon: Padding(padding: EdgeInsets.all(12), child: AppIcon(AppIcons.note, size: 18)),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          ButtonFormat(
            label: 'Guardar cambios',
            icon: AppIcon(AppIcons.check, size: 18, color: context.colorScheme.surface),
            isLoading: _isSaving,
            isExpanded: true,
            onPressed: _save,
          ),
        ],
      ),
    );
  }
}
