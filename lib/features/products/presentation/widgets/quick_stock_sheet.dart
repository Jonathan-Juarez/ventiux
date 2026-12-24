import 'package:flutter/material.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/app_validators.dart';
import '../../../../core/widgets/app_icon.dart';
import '../../../../core/widgets/controls/button_format.dart';
import '../../../../core/widgets/controls/text_field_format.dart';
import '../../../../core/widgets/controls/tonal_pill.dart';
import '../../../../core/widgets/overlays/bottom_sheet_format.dart';
import '../../domain/entities/product.dart';

// Hoja simple con dos modos claros: agregar reposición o corregir conteo manual
class QuickStockSheet {
  static Future<void> show({
    required BuildContext context,
    required Product product,
    required Future<void> Function({required int quantityAdded, required double investmentAmount, required String note}) onAddStock,
    required Future<void> Function(int newStock) onAdjustCount,
  }) {
    return BottomSheetFormat.show(
      context: context,
      title: 'Stock de producto',
      subtitle: product.name,
      builder: (_) => _QuickStockBody(product: product, onAddStock: onAddStock, onAdjustCount: onAdjustCount),
    );
  }
}

class _QuickStockBody extends StatefulWidget {
  final Product product;
  final Future<void> Function({required int quantityAdded, required double investmentAmount, required String note}) onAddStock;
  final Future<void> Function(int newStock) onAdjustCount;

  const _QuickStockBody({required this.product, required this.onAddStock, required this.onAdjustCount});

  @override
  State<_QuickStockBody> createState() => _QuickStockBodyState();
}

class _QuickStockBodyState extends State<_QuickStockBody> {
  final _formKey = GlobalKey<FormState>();
  final _qtyController = TextEditingController();
  final _investmentController = TextEditingController();
  final _noteController = TextEditingController();
  late final TextEditingController _overrideController;
  bool _isOverrideMode = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _overrideController = TextEditingController(text: '${widget.product.stock}');
  }

  @override
  void dispose() {
    _qtyController.dispose();
    _investmentController.dispose();
    _noteController.dispose();
    _overrideController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    if (_isOverrideMode) {
      final finalStock = int.parse(_overrideController.text.trim());
      Navigator.pop(context);
      await widget.onAdjustCount(finalStock);
      return;
    }

    final qty = int.parse(_qtyController.text.trim());
    final invText = _investmentController.text.trim();
    final inv = invText.isEmpty ? 0.0 : double.parse(invText);
    final note = _noteController.text.trim();
    Navigator.pop(context);
    await widget.onAddStock(quantityAdded: qty, investmentAmount: inv, note: note);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final addedQty = int.tryParse(_qtyController.text.trim()) ?? 0;
    final inv = double.tryParse(_investmentController.text.trim()) ?? 0.0;
    final nextStock = p.stock + addedQty;
    final nextCost = nextStock > 0 ? ((p.stock * p.costPrice) + inv) / nextStock : 0.0;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('Agregar stock')),
              ButtonSegment(value: true, label: Text('Corregir conteo')),
            ],
            selected: {_isOverrideMode},
            showSelectedIcon: false,
            onSelectionChanged: (val) => setState(() => _isOverrideMode = val.first),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Ahora tienes ${p.stock} ${p.unit}${p.costPrice > 0 ? " · Costo por unidad: \$${p.costPrice.toStringAsFixed(2)}" : ""}',
            style: context.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: AppSpacing.sm),
          if (!_isOverrideMode) ...[
            Text('¿Cuántas piezas agregas? *', style: context.textTheme.labelMedium),
            const SizedBox(height: AppSpacing.xxs),
            TextFieldFormat(
              controller: _qtyController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(hintText: 'Ej: 10'),
              onChanged: (_) => setState(() {}),
              validator: (val) => AppValidators.positiveInt(val, requiredMessage: 'Ingresa cuántas piezas agregas'),
            ),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final delta in [1, 5, 10, 20])
                  TonalPill(
                    label: '+$delta',
                    onTap: () {
                      final current = int.tryParse(_qtyController.text.trim()) ?? 0;
                      _qtyController.text = '${current + delta}';
                      setState(() {});
                    },
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text('¿Cuánto gastaste en esta reposición? (opcional)', style: context.textTheme.labelMedium),
            const SizedBox(height: 2),
            Text(
              'Total pagado por estas piezas nuevas. Se promedia con tu costo actual.',
              style: context.textTheme.bodySmall,
            ),
            const SizedBox(height: AppSpacing.xxs),
            TextFieldFormat(
              controller: _investmentController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                hintText: 'Ej: 150.00 (deja vacío si no hubo gasto)',
                prefixIcon: Padding(padding: EdgeInsets.all(12), child: AppIcon(AppIcons.dollar, size: 18)),
              ),
              onChanged: (_) => setState(() {}),
              validator: AppValidators.nonNegativeNumber,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text('Nota (opcional)', style: context.textTheme.labelMedium),
            const SizedBox(height: AppSpacing.xxs),
            TextFieldFormat(
              controller: _noteController,
              maxLines: 2,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(hintText: 'Ej: Compra en mercado o proveedor'),
            ),
            if (addedQty > 0) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Quedarán $nextStock ${p.unit} · Costo por unidad: \$${nextCost.toStringAsFixed(2)}',
                style: context.textTheme.bodySmall?.copyWith(color: context.colorScheme.primary, fontWeight: FontWeight.w600),
              ),
            ],
          ] else ...[
            Text('¿Cuántas piezas hay realmente? *', style: context.textTheme.labelMedium),
            const SizedBox(height: 2),
            Text(
              'Úsalo solo para mermas o errores de conteo. No cambia tu costo por unidad.',
              style: context.textTheme.bodySmall,
            ),
            const SizedBox(height: AppSpacing.xxs),
            TextFieldFormat(
              controller: _overrideController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(hintText: '0'),
              validator: (val) => AppValidators.nonNegativeInt(
                val,
                required: true,
                requiredMessage: 'Ingresa el stock real',
                message: 'No puede ser negativo',
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          ButtonFormat(
            label: _isOverrideMode ? 'Guardar conteo' : 'Agregar stock',
            isLoading: _isSaving,
            isExpanded: true,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}
