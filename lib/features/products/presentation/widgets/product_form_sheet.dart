import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/utils/app_validators.dart';
import '../../../../core/utils/image_storage_helper.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_icon.dart';
import '../../../../core/widgets/controls/button_format.dart';
import '../../../../core/widgets/controls/text_field_format.dart';
import '../../../../core/widgets/overlays/bottom_sheet_format.dart';
import '../../../../core/widgets/overlays/snack_bar_format.dart';
import '../../../settings/presentation/providers/settings_provider.dart';
import '../../domain/entities/product.dart';
import '../providers/product_riverpod.dart';

// Hoja glass de alta rápida y edición de productos
class ProductFormSheet {
  static Future<void> show({required BuildContext context, Product? product}) {
    return BottomSheetFormat.show(
      context: context,
      title: product != null ? 'Editar producto' : 'Nuevo producto',
      builder: (_) => _ProductFormBody(product: product),
    );
  }
}

class _ProductFormBody extends ConsumerStatefulWidget {
  final Product? product;
  const _ProductFormBody({this.product});

  @override
  ConsumerState<_ProductFormBody> createState() => _ProductFormBodyState();
}

class _ProductFormBodyState extends ConsumerState<_ProductFormBody> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _salePriceController;
  late final TextEditingController _investmentController;
  late final TextEditingController _stockController;
  late final TextEditingController _bundleQtyController;
  late final TextEditingController _bundlePriceController;
  late final TextEditingController _loyaltyGoalController;
  String _initialInvestment = '';
  String _initialStock = '';
  String? _imagePath;
  bool _isSaving = false;
  late bool _showMoreDetails;

  late final TextEditingController _categoryController;
  final _categoryFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    _showMoreDetails = p != null;
    _nameController = TextEditingController(text: p?.name ?? '');
    _descriptionController = TextEditingController(text: p?.description ?? '');
    _salePriceController = TextEditingController(
      text: p != null ? p.salePrice.toStringAsFixed(2) : '',
    );
    _stockController = TextEditingController(
      text: p != null ? p.stock.toString() : '',
    );
    final initialInv = (p != null && p.costPrice > 0 && p.stock > 0)
        ? (p.costPrice * p.stock).toStringAsFixed(2)
        : '';
    _investmentController = TextEditingController(text: initialInv);
    _initialInvestment = initialInv;
    _initialStock = _stockController.text;
    _imagePath = p?.imagePath;
    _bundleQtyController = TextEditingController(
      text: p?.bundleQuantity?.toString() ?? '',
    );
    _bundlePriceController = TextEditingController(
      text: p?.bundlePrice != null ? p!.bundlePrice!.toStringAsFixed(2) : '',
    );
    _loyaltyGoalController = TextEditingController(
      text: p?.loyaltyGoal?.toString() ?? '',
    );
    _categoryController = TextEditingController(text: p?.category ?? '');
    _categoryFocusNode.addListener(_onCategoryFocusChanged);
  }

  void _onCategoryFocusChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _salePriceController.dispose();
    _investmentController.dispose();
    _stockController.dispose();
    _categoryFocusNode.removeListener(_onCategoryFocusChanged);
    _categoryFocusNode.dispose();
    _categoryController.dispose();
    _bundleQtyController.dispose();
    _bundlePriceController.dispose();
    _loyaltyGoalController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final savedPath = await ImageStorageHelper.pickCropAndSaveWebp(
        context: context,
        source: source,
        folderName: 'product_images',
        filePrefix: 'prod',
      );
      if (savedPath == null || !mounted) return;
      setState(() => _imagePath = savedPath);
    } catch (_) {
      if (!mounted) return;
      SnackBarFormat().show(
        context,
        'No se pudo cargar o recortar la imagen.',
        isError: true,
      );
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    final defaultMin = ref.read(settingsProvider).defaultMinStock;
    final stock = int.tryParse(_stockController.text.trim()) ?? 0;
    final invText = _investmentController.text.trim();
    final stockText = _stockController.text.trim();
    final investmentUnchanged =
        widget.product != null &&
        invText == _initialInvestment &&
        stockText == _initialStock;
    final investment = double.tryParse(invText) ?? 0.0;
    final costPrice = investmentUnchanged
        ? widget.product!.costPrice
        : (stock > 0 ? investment / stock : 0.0);
    final bundleQty = int.tryParse(_bundleQtyController.text.trim());
    final bundlePrice = double.tryParse(_bundlePriceController.text.trim());
    final hasValidBundle =
        bundleQty != null &&
        bundleQty >= 2 &&
        bundlePrice != null &&
        bundlePrice > 0;
    final category = _categoryController.text.trim();
    if (category.isEmpty) {
      SnackBarFormat().show(
        context,
        'Escribe o elige una categoría.',
        isError: true,
      );
      return;
    }
    await ref.read(savedCategoriesProvider.notifier).add(category);
    final loyaltyGoal = int.tryParse(_loyaltyGoalController.text.trim());
    final hasValidLoyalty = loyaltyGoal != null && loyaltyGoal >= 2;
    final product = Product(
      id: widget.product?.id,
      name: _nameController.text.trim(),
      description: _descriptionController.text.trim(),
      category: category,
      costPrice: costPrice,
      salePrice: double.tryParse(_salePriceController.text.trim()) ?? 0.0,
      stock: stock,
      minStock: widget.product?.minStock ?? defaultMin,
      unit: 'unidad',
      barcode: widget.product?.barcode,
      imagePath: _imagePath,
      bundleQuantity: hasValidBundle ? bundleQty : null,
      bundlePrice: hasValidBundle ? bundlePrice : null,
      loyaltyGoal: hasValidLoyalty ? loyaltyGoal : null,
      loyaltyReward: hasValidLoyalty ? widget.product?.loyaltyReward : null,
      isActive: widget.product?.isActive ?? true,
    );

    final notifier = ref.read(productProvider.notifier);
    final ok = widget.product == null
        ? await notifier.addProduct(product)
        : await notifier.updateProduct(product);

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (ok) {
      Navigator.pop(context);
      SnackBarFormat().show(
        context,
        widget.product == null
            ? 'Producto registrado correctamente.'
            : 'Cambios guardados en el producto.',
      );
    } else {
      final err =
          ref.read(productProvider).errorMessage ??
          'No se pudo guardar el producto.';
      SnackBarFormat().show(context, err, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.product != null;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _ProductImagePicker(
            imagePath: _imagePath,
            onPickGallery: () => _pickImage(ImageSource.gallery),
            onPickCamera: () => _pickImage(ImageSource.camera),
            onRemove: () => setState(() => _imagePath = null),
          ),
          const SizedBox(height: AppSpacing.sm),
          const _FieldLabel(label: 'Nombre del producto', isRequired: true),
          TextFieldFormat(
            controller: _nameController,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              hintText: 'Ej: Pan integral',
              prefixIcon: Padding(
                padding: EdgeInsets.all(12),
                child: AppIcon(AppIcons.tag, size: 18),
              ),
            ),
            validator: (val) => AppValidators.requiredText(
              val,
              'Ingresa el nombre del producto',
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _FieldLabel(
                      label: 'Precio de venta',
                      isRequired: true,
                    ),
                    TextFieldFormat(
                      controller: _salePriceController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        hintText: '0.00',
                        prefixIcon: Padding(
                          padding: EdgeInsets.all(12),
                          child: AppIcon(AppIcons.dollar, size: 18),
                        ),
                      ),
                      validator: AppValidators.positiveNumber,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _FieldLabel(label: 'Stock actual', isRequired: true),
                    TextFieldFormat(
                      controller: _stockController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(hintText: '0'),
                      onChanged: (_) => setState(() {}),
                      validator: (val) => AppValidators.nonNegativeInt(
                        val,
                        required: true,
                        message: 'Inválido',
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          const _FieldLabel(
            label: 'Costo total de compra',
            isRequired: false,
          ),
          Text(
            'Total que pagaste por comprar o preparar este stock. Sirve para calcular tu ganancia.',
            style: context.textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.xxs),
          TextFieldFormat(
            controller: _investmentController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              hintText: 'Ej: 200.00',
              prefixIcon: Padding(
                padding: EdgeInsets.all(12),
                child: AppIcon(AppIcons.dollar, size: 18),
              ),
            ),
            onChanged: (_) => setState(() {}),
            validator: AppValidators.nonNegativeNumber,
          ),
          Builder(
            builder: (context) {
              final stock = int.tryParse(_stockController.text.trim()) ?? 0;
              final inv =
                  double.tryParse(_investmentController.text.trim()) ?? 0.0;
              if (stock <= 0 || inv <= 0) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xxs),
                child: Text(
                  'Costo por unidad: \$${(inv / stock).toStringAsFixed(2)}',
                  style: context.textTheme.bodySmall?.copyWith(
                    color: context.colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          const _FieldLabel(label: 'Categoría', isRequired: true),
          Builder(
            builder: (context) {
              final saved = ref.watch(savedCategoriesProvider);
              final typed = _categoryController.text.trim();
              final query = typed.toLowerCase();
              final matches = query.isEmpty
                  ? saved
                  : saved
                        .where((c) => c.toLowerCase().contains(query))
                        .toList();
              final exactExists =
                  typed.isEmpty || saved.any((c) => c.toLowerCase() == query);
              final showSuggestions =
                  _categoryFocusNode.hasFocus &&
                  (matches.isNotEmpty || !exactExists);

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFieldFormat(
                    controller: _categoryController,
                    focusNode: _categoryFocusNode,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      hintText: 'Ej: Alimentos',
                      suffixIcon: typed.isNotEmpty
                          ? IconButton(
                              tooltip: 'Limpiar categoría',
                              icon: AppIcon(
                                AppIcons.close,
                                size: 16,
                                color: context.colorScheme.onSurfaceVariant,
                              ),
                              onPressed: () =>
                                  setState(() => _categoryController.clear()),
                            )
                          : null,
                    ),
                    onChanged: (_) => setState(() {}),
                    validator: (val) => AppValidators.requiredText(
                      val,
                      'Escribe o elige una categoría',
                    ),
                  ),
                  if (showSuggestions)
                    Container(
                      margin: const EdgeInsets.only(top: AppSpacing.xxs),
                      constraints: const BoxConstraints(maxHeight: 176),
                      decoration: BoxDecoration(
                        color: AppColor.tonalBg(context),
                        borderRadius: AppSpacing.borderSmall,
                        border: Border.all(
                          color: AppColor.tonalBorder(context),
                        ),
                      ),
                      child: ListView(
                        shrinkWrap: true,
                        padding: EdgeInsets.zero,
                        children: [
                          if (!exactExists)
                            InkWell(
                              onTap: () async {
                                await ref
                                    .read(savedCategoriesProvider.notifier)
                                    .add(typed);
                                if (!mounted) return;
                                _categoryFocusNode.unfocus();
                                SnackBarFormat().show(
                                  this.context,
                                  'Categoría "$typed" guardada.',
                                );
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm,
                                  vertical: 10,
                                ),
                                child: Text(
                                  '+ Guardar "$typed"',
                                  style: context.textTheme.labelMedium
                                      ?.copyWith(
                                        color: context.colorScheme.primary,
                                      ),
                                ),
                              ),
                            ),
                          for (final cat in matches)
                            Row(
                              children: [
                                Expanded(
                                  child: InkWell(
                                    onTap: () {
                                      setState(
                                        () => _categoryController.text = cat,
                                      );
                                      _categoryFocusNode.unfocus();
                                    },
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: AppSpacing.sm,
                                        vertical: 10,
                                      ),
                                      child: Text(
                                        cat,
                                        style: context.textTheme.bodyMedium,
                                      ),
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Eliminar sugerencia',
                                  icon: AppIcon(
                                    AppIcons.delete,
                                    size: 16,
                                    color: context.colorScheme.error,
                                  ),
                                  onPressed: () => ref
                                      .read(savedCategoriesProvider.notifier)
                                      .remove(cat),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          if (!isEditing)
            InkWell(
              borderRadius: AppSpacing.borderSmall,
              onTap: () => setState(() => _showMoreDetails = !_showMoreDetails),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Más detalles (opcional)',
                        style: context.textTheme.titleSmall?.copyWith(
                          color: context.colorScheme.primary,
                        ),
                      ),
                    ),
                    AppIcon(
                      _showMoreDetails
                          ? AppIcons.chevronUp
                          : AppIcons.chevronDown,
                      size: 18,
                      color: context.colorScheme.primary,
                    ),
                  ],
                ),
              ),
            ),
          if (_showMoreDetails) ...[
            if (isEditing)
              Divider(height: AppSpacing.md, color: AppColor.divider(context)),
            const _FieldLabel(label: 'Precio por cantidad', isRequired: false),
            Text(
              'Ejemplo: 3 piezas por \$50. Se aplica solo al cobrar.',
              style: context.textTheme.bodySmall,
            ),
            const SizedBox(height: AppSpacing.xxs),
            Row(
              children: [
                Expanded(
                  child: TextFieldFormat(
                    controller: _bundleQtyController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      hintText: 'Piezas (ej. 3)',
                    ),
                    validator: (val) {
                      final trimmed = (val ?? '').trim();
                      final priceFilled = _bundlePriceController.text
                          .trim()
                          .isNotEmpty;
                      if (trimmed.isEmpty)
                        return priceFilled ? 'Indica piezas' : null;
                      final parsed = int.tryParse(trimmed);
                      return parsed == null || parsed < 2 ? 'Mínimo 2' : null;
                    },
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: TextFieldFormat(
                    controller: _bundlePriceController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      hintText: 'Total (ej. 50.00)',
                      prefixIcon: Padding(
                        padding: EdgeInsets.all(12),
                        child: AppIcon(AppIcons.dollar, size: 18),
                      ),
                    ),
                    validator: (val) {
                      final trimmed = (val ?? '').trim();
                      final qtyFilled = _bundleQtyController.text
                          .trim()
                          .isNotEmpty;
                      if (trimmed.isEmpty)
                        return qtyFilled ? 'Indica precio' : null;
                      return AppValidators.positiveNumber(trimmed);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            const _FieldLabel(label: 'Tarjeta de lealtad', isRequired: false),
            Text(
              'Al juntar la meta, el cliente recibe 1 unidad gratis de este producto.',
              style: context.textTheme.bodySmall,
            ),
            const SizedBox(height: AppSpacing.xxs),
            TextFieldFormat(
              controller: _loyaltyGoalController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(hintText: 'Meta (ej. 10)'),
              validator: (val) {
                final trimmed = (val ?? '').trim();
                if (trimmed.isEmpty) return null;
                final parsed = int.tryParse(trimmed);
                return parsed == null || parsed < 2 ? 'Mínimo 2' : null;
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            const _FieldLabel(
              label: 'Descripción o detalles',
              isRequired: false,
            ),
            TextFieldFormat(
              controller: _descriptionController,
              maxLines: 2,
              decoration: const InputDecoration(
                hintText: 'Presentación, marca o notas de conservación',
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          ButtonFormat(
            label: isEditing ? 'Guardar cambios' : 'Registrar producto',
            icon: AppIcon(
              AppIcons.check,
              size: 18,
              color: context.colorScheme.surface,
            ),
            isLoading: _isSaving,
            isExpanded: true,
            onPressed: _save,
          ),
        ],
      ),
    );
  }
}

class _ProductImagePicker extends StatelessWidget {
  final String? imagePath;
  final VoidCallback onPickGallery;
  final VoidCallback onPickCamera;
  final VoidCallback onRemove;

  const _ProductImagePicker({
    required this.imagePath,
    required this.onPickGallery,
    required this.onPickCamera,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final hasImage = imagePath != null && imagePath!.isNotEmpty;
    return Row(
      children: [
        ClipRRect(
          borderRadius: AppSpacing.borderSmall,
          child: Container(
            width: 72,
            height: 72,
            color: AppColor.tonalBg(context),
            child: hasImage
                ? Image.file(
                    File(imagePath!),
                    cacheWidth: 400,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Center(
                      child: AppIcon(
                        AppIcons.food,
                        size: 28,
                        color: context.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  )
                : Center(
                    child: AppIcon(
                      AppIcons.food,
                      size: 28,
                      color: context.colorScheme.onSurfaceVariant,
                    ),
                  ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Foto del producto (opcional)',
                style: context.textTheme.labelMedium,
              ),
              const SizedBox(height: AppSpacing.xxs),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  ButtonFormat(
                    label: 'Galería',
                    variant: ButtonFormatVariant.secondary,
                    onPressed: onPickGallery,
                  ),
                  ButtonFormat(
                    label: 'Cámara',
                    variant: ButtonFormatVariant.secondary,
                    onPressed: onPickCamera,
                  ),
                  if (hasImage)
                    ButtonFormat(
                      label: 'Quitar',
                      variant: ButtonFormatVariant.text,
                      onPressed: onRemove,
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String label;
  final bool isRequired;
  const _FieldLabel({required this.label, required this.isRequired});

  @override
  Widget build(BuildContext context) {
    final suffix = isRequired ? ' *' : ' (opcional)';
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xxs),
      child: Text('$label$suffix', style: context.textTheme.labelMedium),
    );
  }
}
