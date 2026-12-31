import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../../../core/utils/app_currency.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_icon.dart';
import '../../../../core/widgets/controls/button_format.dart';
import '../../../../core/widgets/overlays/bottom_sheet_format.dart';
import '../../../../core/widgets/overlays/snack_bar_format.dart';
import '../../../settings/presentation/providers/settings_provider.dart';
import '../../data/services/catalog_pdf_service.dart';
import '../providers/product_riverpod.dart';

// Selector de productos y combos para generar y compartir un catálogo PDF por WhatsApp
class CatalogExportSheet {
  static Future<void> show({required BuildContext context}) {
    return BottomSheetFormat.show(
      context: context,
      title: 'Catálogo PDF',
      builder: (_) => const _CatalogExportBody(),
    );
  }
}

class _CatalogExportBody extends ConsumerStatefulWidget {
  const _CatalogExportBody();

  @override
  ConsumerState<_CatalogExportBody> createState() => _CatalogExportBodyState();
}

class _CatalogExportBodyState extends ConsumerState<_CatalogExportBody> {
  final _currency = AppCurrency.formatter;
  final Set<int> _selectedProductIds = {};
  final Set<int> _selectedComboIds = {};
  bool _isGenerating = false;

  int get _selectedCount => _selectedProductIds.length + _selectedComboIds.length;

  Future<void> _generateAndShare() async {
    if (_selectedCount == 0) {
      SnackBarFormat().show(context, 'Selecciona al menos un producto o combo.', isError: true);
      return;
    }

    setState(() => _isGenerating = true);
    try {
      final productState = ref.read(productProvider);
      final settings = ref.read(settingsProvider);
      final productsById = productState.productsById;
      final selectedProducts = productState.products.where((p) => p.id != null && _selectedProductIds.contains(p.id)).toList();
      final selectedCombos = productState.combos.where((c) => c.id != null && _selectedComboIds.contains(c.id)).toList();

      final bytes = await CatalogPdfService.generateCatalogPdf(
        products: selectedProducts,
        combos: selectedCombos,
        productsById: productsById,
        businessName: settings.businessName,
        businessLogoPath: settings.businessLogoPath,
      );

      final safeName = (settings.businessName.trim().isNotEmpty ? settings.businessName.trim() : 'Ventiux')
          .replaceAll(RegExp(r'[^a-zA-Z0-9_-]+'), '_');
      final stamp = DateFormat('yyyyMMdd').format(DateTime.now());
      final tempDir = await getTemporaryDirectory();
      final filePath = p.join(tempDir.path, 'Catalogo_${safeName}_$stamp.pdf');
      await File(filePath).writeAsBytes(bytes, flush: true);

      await SharePlus.instance.share(
        ShareParams(files: [XFile(filePath, mimeType: 'application/pdf')], subject: 'Catálogo $safeName'),
      );
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) SnackBarFormat().show(context, 'No se pudo generar el catálogo PDF.', isError: true);
    } finally {
      if (mounted) setState(() => _isGenerating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final productState = ref.watch(productProvider);
    final products = productState.allProducts.isNotEmpty ? productState.allProducts : productState.products;
    final combos = productState.combos;
    final productsById = productState.productsById;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text('$_selectedCount seleccionados', style: context.textTheme.labelMedium),
            ),
            ButtonFormat(
              label: 'Seleccionar todo',
              variant: ButtonFormatVariant.text,
              onPressed: () => setState(() {
                _selectedProductIds
                  ..clear()
                  ..addAll(products.map((p) => p.id).whereType<int>());
                _selectedComboIds
                  ..clear()
                  ..addAll(combos.map((c) => c.id).whereType<int>());
              }),
            ),
            ButtonFormat(
              label: 'Limpiar',
              variant: ButtonFormatVariant.text,
              onPressed: () => setState(() {
                _selectedProductIds.clear();
                _selectedComboIds.clear();
              }),
            ),
          ],
        ),
        if (products.isNotEmpty) ...[
          Divider(color: AppColor.divider(context)),
          const SizedBox(height: AppSpacing.xs),
          Text('Productos', style: context.textTheme.titleSmall),
          for (final product in products)
            if (product.id != null)
              CheckboxListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                value: _selectedProductIds.contains(product.id),
                controlAffinity: ListTileControlAffinity.leading,
                secondary: _MiniThumb(imagePath: product.imagePath),
                title: Text(product.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text(
                  product.hasBundle
                      ? '${_currency.format(product.salePrice)} · ${product.bundleQuantity}× ${_currency.format(product.bundlePrice)}'
                      : _currency.format(product.salePrice),
                  style: context.textTheme.bodySmall,
                ),
                onChanged: (checked) => setState(() {
                  if (checked == true) {
                    _selectedProductIds.add(product.id!);
                  } else {
                    _selectedProductIds.remove(product.id!);
                  }
                }),
              ),
        ],
        if (combos.isNotEmpty) ...[
          Divider(color: AppColor.divider(context)),
          const SizedBox(height: AppSpacing.xs),
          Text('Combos', style: context.textTheme.titleSmall),
          for (final combo in combos)
            if (combo.id != null)
              CheckboxListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                value: _selectedComboIds.contains(combo.id),
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(combo.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text(
                  combo.savings(productsById) > 0
                      ? '${_currency.format(combo.salePrice)} · Descuento ${_currency.format(combo.savings(productsById))}'
                      : _currency.format(combo.salePrice),
                  style: context.textTheme.bodySmall,
                ),
                onChanged: (checked) => setState(() {
                  if (checked == true) {
                    _selectedComboIds.add(combo.id!);
                  } else {
                    _selectedComboIds.remove(combo.id!);
                  }
                }),
              ),
        ],
        if (products.isEmpty && combos.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Text('Primero agrega productos o combos para crear tu catálogo.', textAlign: TextAlign.center, style: context.textTheme.bodySmall),
          ),
        const SizedBox(height: AppSpacing.md),
        ButtonFormat(
          label: 'Compartir catálogo PDF',
          icon: AppIcon(AppIcons.pdf, size: 17, color: context.colorScheme.surface),
          isLoading: _isGenerating,
          isExpanded: true,
          onPressed: _isGenerating ? null : _generateAndShare,
        ),
      ],
    );
  }
}

class _MiniThumb extends StatelessWidget {
  final String? imagePath;
  const _MiniThumb({this.imagePath});

  @override
  Widget build(BuildContext context) {
    final hasImage = imagePath != null && imagePath!.isNotEmpty;
    return ClipRRect(
      borderRadius: AppSpacing.borderSmall,
      child: Container(
        width: 36,
        height: 36,
        color: AppColor.tonalBg(context),
        child: hasImage
            ? Image.file(
                File(imagePath!),
                cacheWidth: 160,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Center(child: AppIcon(AppIcons.food, size: 16, color: context.colorScheme.onSurfaceVariant)),
              )
            : Center(child: AppIcon(AppIcons.food, size: 16, color: context.colorScheme.onSurfaceVariant)),
      ),
    );
  }
}
