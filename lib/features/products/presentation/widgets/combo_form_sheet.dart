import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/app_validators.dart';
import '../../../../core/widgets/app_icon.dart';
import '../../../../core/widgets/controls/button_format.dart';
import '../../../../core/widgets/controls/text_field_format.dart';
import '../../../../core/widgets/overlays/bottom_sheet_format.dart';
import '../../../../core/widgets/overlays/snack_bar_format.dart';
import '../../domain/entities/combo.dart';
import '../../domain/entities/product.dart';
import '../providers/product_riverpod.dart';
import 'product_picker_sheet.dart';

// Hoja limpia para crear o editar combos exigiendo mínimo 2 productos distintos
class ComboFormSheet {
  static Future<void> show({required BuildContext context, Combo? combo}) {
    return BottomSheetFormat.show(
      context: context,
      title: combo != null ? 'Editar combo' : 'Nuevo combo',
      builder: (_) => _ComboFormBody(combo: combo),
    );
  }
}

class _ComboFormBody extends ConsumerStatefulWidget {
  final Combo? combo;
  const _ComboFormBody({this.combo});

  @override
  ConsumerState<_ComboFormBody> createState() => _ComboFormBodyState();
}

class _ComboFormBodyState extends ConsumerState<_ComboFormBody> {
  final _formKey = GlobalKey<FormState>();
  final _currencyFormatter = NumberFormat.currency(
    locale: 'es_MX',
    symbol: '\$',
  );
  late final TextEditingController _nameController;
  late final TextEditingController _priceController;
  late final TextEditingController _descController;
  late final Map<int, int> _selectedQty;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final c = widget.combo;
    _nameController = TextEditingController(text: c?.name ?? '');
    _priceController = TextEditingController(
      text: c != null ? c.salePrice.toStringAsFixed(2) : '',
    );
    _descController = TextEditingController(text: c?.description ?? '');
    _selectedQty = {
      for (final item in (c?.items ?? const <ComboItem>[]))
        item.productId: item.quantity,
    };
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _descController.dispose();
    super.dispose();
  }

  double _regularPrice(Map<int, Product> byId) => _selectedQty.entries.fold(
    0.0,
    (sum, e) => sum + ((byId[e.key]?.salePrice ?? 0.0) * e.value),
  );

  Future<void> _openProductPicker(Map<int, Product> byId) async {
    final available = byId.values
        .where((p) => p.id != null && !_selectedQty.containsKey(p.id))
        .toList();
    if (available.isEmpty) {
      SnackBarFormat().show(
        context,
        'Ya agregaste todos los productos disponibles.',
      );
      return;
    }
    final picked = await ProductPickerSheet.show(
      context: context,
      title: 'Agregar producto al combo',
      products: available,
      subtitleBuilder: (p) => _currencyFormatter.format(p.salePrice),
    );
    if (picked?.id == null || !mounted) return;
    setState(() => _selectedQty[picked!.id!] = 1);
  }

  Future<void> _save(Map<int, Product> byId) async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedQty.length < 2) {
      SnackBarFormat().show(
        context,
        'Un combo necesita al menos 2 productos distintos. Para varias piezas del mismo producto usa "Precio por cantidad".',
        isError: true,
      );
      return;
    }
    final price = double.tryParse(_priceController.text.trim()) ?? 0.0;
    final regular = _regularPrice(byId);
    if (regular > 0 && price >= regular) {
      SnackBarFormat().show(
        context,
        'El precio del combo debe ser menor al precio normal (${_currencyFormatter.format(regular)}).',
        isError: true,
      );
      return;
    }

    setState(() => _isSaving = true);
    final combo = Combo(
      id: widget.combo?.id,
      name: _nameController.text.trim(),
      description: _descController.text.trim(),
      salePrice: price,
      items: _selectedQty.entries
          .map((e) => ComboItem(productId: e.key, quantity: e.value))
          .toList(),
    );

    final notifier = ref.read(productProvider.notifier);
    final ok = widget.combo == null
        ? await notifier.addCombo(combo)
        : await notifier.updateCombo(combo);
    if (!mounted) return;
    setState(() => _isSaving = false);

    if (ok) {
      Navigator.pop(context);
      SnackBarFormat().show(
        context,
        widget.combo == null
            ? 'Combo creado correctamente.'
            : 'Combo actualizado.',
      );
    } else {
      SnackBarFormat().show(
        context,
        ref.read(productProvider).errorMessage ??
            'No se pudo guardar el combo.',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final productsById = ref.watch(productProvider).productsById;
    final regular = _regularPrice(productsById);
    final enteredPrice = double.tryParse(_priceController.text.trim()) ?? 0.0;
    final savings = regular > enteredPrice && enteredPrice > 0
        ? regular - enteredPrice
        : 0.0;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Nombre del combo *', style: context.textTheme.labelMedium),
          const SizedBox(height: AppSpacing.xxs),
          TextFieldFormat(
            controller: _nameController,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              hintText: 'Ej: Combo desayuno, Dúo merienda',
            ),
            validator: (val) =>
                AppValidators.requiredText(val, 'Ingresa el nombre del combo'),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Productos incluidos (mínimo 2 distintos) *',
            style: context.textTheme.labelMedium,
          ),
          const SizedBox(height: 2),
          Text(
            'Sus fotos se usarán automáticamente en la tarjeta del combo.',
            style: context.textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.xs),
          for (final entry in _selectedQty.entries) ...[
            Builder(
              builder: (_) {
                final product = productsById[entry.key];
                final qty = entry.value;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      _SmallThumb(imagePath: product?.imagePath),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              product?.name ?? 'Producto eliminado',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.textTheme.bodyMedium,
                            ),
                            if (product != null)
                              Text(
                                _currencyFormatter.format(
                                  product.salePrice * qty,
                                ),
                                style: context.textTheme.bodySmall,
                              ),
                          ],
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: AppIcon(
                          AppIcons.minus,
                          size: 17,
                          color: context.colorScheme.error,
                        ),
                        onPressed: () => setState(() {
                          if (qty <= 1) {
                            _selectedQty.remove(entry.key);
                          } else {
                            _selectedQty[entry.key] = qty - 1;
                          }
                        }),
                      ),
                      Text('$qty', style: context.textTheme.titleSmall),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: AppIcon(
                          AppIcons.plus,
                          size: 18,
                          color: context.colorScheme.onSurface,
                        ),
                        onPressed: () =>
                            setState(() => _selectedQty[entry.key] = qty + 1),
                      ),
                    ],
                  ),
                );
              },
            ),
            Divider(height: 1, color: AppColor.divider(context)),
          ],
          const SizedBox(height: AppSpacing.xs),
          ButtonFormat(
            label: 'Agregar producto',
            variant: ButtonFormatVariant.secondary,
            icon: AppIcon(
              AppIcons.add,
              size: 17,
              color: context.colorScheme.onSurface,
            ),
            onPressed: () => _openProductPicker(productsById),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Precio del combo (MXN) *',
            style: context.textTheme.labelMedium,
          ),
          const SizedBox(height: AppSpacing.xxs),
          TextFieldFormat(
            controller: _priceController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              hintText: '0.00',
              prefixIcon: Padding(
                padding: EdgeInsets.all(12),
                child: AppIcon(AppIcons.dollar, size: 18),
              ),
            ),
            onChanged: (_) => setState(() {}),
            validator: (val) => AppValidators.positiveNumber(
              val,
              requiredMessage: 'Ingresa un precio mayor a 0',
              message: 'Ingresa un precio mayor a 0',
            ),
          ),
          if (regular > 0) ...[
            const SizedBox(height: AppSpacing.xxs),
            Text(
              savings > 0
                  ? 'Normal: ${_currencyFormatter.format(regular)} · Descuento: ${_currencyFormatter.format(savings)}'
                  : 'Precio normal sumado: ${_currencyFormatter.format(regular)}',
              style: context.textTheme.bodySmall?.copyWith(
                color: savings > 0
                    ? context.colorScheme.primary
                    : context.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          Text('Descripción (opcional)', style: context.textTheme.labelMedium),
          const SizedBox(height: AppSpacing.xxs),
          TextFieldFormat(
            controller: _descController,
            maxLines: 2,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              hintText: 'Detalles o condiciones del combo',
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          ButtonFormat(
            label: widget.combo != null ? 'Guardar cambios' : 'Crear combo',
            icon: AppIcon(
              AppIcons.check,
              size: 18,
              color: context.colorScheme.surface,
            ),
            isLoading: _isSaving,
            isExpanded: true,
            onPressed: () => _save(productsById),
          ),
        ],
      ),
    );
  }
}

class _SmallThumb extends StatelessWidget {
  final String? imagePath;
  const _SmallThumb({this.imagePath});

  @override
  Widget build(BuildContext context) {
    final hasImage = imagePath != null && imagePath!.isNotEmpty;
    return ClipRRect(
      borderRadius: AppSpacing.borderSmall,
      child: Container(
        width: 40,
        height: 40,
        color: AppColor.tonalBg(context),
        child: hasImage
            ? Image.file(
                File(imagePath!),
                cacheWidth: 160,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Center(
                  child: AppIcon(
                    AppIcons.food,
                    size: 18,
                    color: context.colorScheme.onSurfaceVariant,
                  ),
                ),
              )
            : Center(
                child: AppIcon(
                  AppIcons.food,
                  size: 18,
                  color: context.colorScheme.onSurfaceVariant,
                ),
              ),
      ),
    );
  }
}
