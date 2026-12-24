import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/app_validators.dart';
import '../../../../core/widgets/app_icon.dart';
import '../../../../core/widgets/controls/app_more_menu.dart';
import '../../../../core/widgets/controls/button_format.dart';
import '../../../../core/widgets/controls/text_field_format.dart';
import '../../../../core/widgets/overlays/bottom_sheet_format.dart';
import '../../../../core/widgets/overlays/dialog_format.dart';
import '../../../../core/widgets/overlays/snack_bar_format.dart';
import '../../../sales/domain/entities/sale.dart';
import '../../domain/entities/customer.dart';
import '../providers/customer_provider.dart';

// Hojas para gestionar clientes frecuentes, elegir uno al cobrar y ver su historial
class CustomersSheet {
  static final _currency = NumberFormat.currency(locale: 'es_MX', symbol: '\$');
  static final _dateFormat = DateFormat('dd/MM/yyyy · HH:mm', 'es');

  static Future<void> showManage(BuildContext context) {
    return BottomSheetFormat.show(
      context: context,
      title: 'Clientes frecuentes',
      subtitle: 'Guarda clientes habituales y consulta su historial',
      builder: (_) => const _CustomersListBody(),
    );
  }

  static Future<Customer?> showForm(BuildContext context, {Customer? existing}) {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(text: existing?.name ?? '');
    final phoneController = TextEditingController(text: existing?.phone ?? '');
    final isEditing = existing != null;

    return BottomSheetFormat.show<Customer>(
      context: context,
      title: isEditing ? 'Editar cliente' : 'Nuevo cliente',
      builder: (ctx) => Consumer(
        builder: (context, ref, _) => Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Nombre *', style: context.textTheme.labelMedium),
              const SizedBox(height: AppSpacing.xxs),
              TextFieldFormat(
                controller: nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  hintText: 'Ej: María López',
                  prefixIcon: Padding(padding: EdgeInsets.all(12), child: AppIcon(AppIcons.user, size: 18)),
                ),
                validator: (val) => AppValidators.requiredText(val, 'Ingresa el nombre del cliente'),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text('Teléfono (opcional)', style: context.textTheme.labelMedium),
              const SizedBox(height: AppSpacing.xxs),
              TextFieldFormat(
                controller: phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(hintText: 'Opcional · Ej: 5512345678'),
              ),
              const SizedBox(height: AppSpacing.lg),
              ButtonFormat(
                label: isEditing ? 'Guardar cambios' : 'Guardar cliente',
                isExpanded: true,
                onPressed: () async {
                  if (!formKey.currentState!.validate()) return;
                  final name = nameController.text.trim();
                  final phone = phoneController.text.trim();
                  if (isEditing) {
                    final updated = existing.copyWith(name: name, phone: phone.isEmpty ? null : phone, clearPhone: phone.isEmpty);
                    final ok = await ref.read(customerProvider.notifier).updateCustomer(updated);
                    if (ctx.mounted && ok) Navigator.pop(ctx, updated);
                  } else {
                    final created = await ref.read(customerProvider.notifier).createCustomer(name: name, phone: phone);
                    if (ctx.mounted && created != null) Navigator.pop(ctx, created);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  static Future<void> showHistory(BuildContext context, Customer customer) {
    return BottomSheetFormat.show(
      context: context,
      title: customer.name,
      subtitle: customer.phone?.isNotEmpty == true ? 'Tel: ${customer.phone}' : 'Sin teléfono registrado',
      builder: (ctx) => Consumer(
        builder: (context, ref, _) => FutureBuilder<List<Sale>>(
          future: ref.read(customerProvider.notifier).getCustomerHistory(customer),
          builder: (context, snap) {
            if (!snap.hasData) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
                child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
              );
            }
            final sales = snap.data!;
            if (sales.isEmpty) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                child: Text('Aún no hay tickets registrados para este cliente.', style: context.textTheme.bodyMedium),
              );
            }
            final totalSpent = sales.fold(0.0, (s, e) => s + e.totalAmount);
            final totalPending = sales.fold(0.0, (s, e) => s + e.pendingBalance);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _MiniStat(label: 'Comprado (${sales.length})', value: _currency.format(totalSpent)),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: _MiniStat(
                        label: 'Saldo pendiente',
                        value: _currency.format(totalPending),
                        valueColor: totalPending > 0 ? context.colorScheme.error : context.colorScheme.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                for (var i = 0; i < sales.length; i++) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(_dateFormat.format(sales[i].dateTime), style: context.textTheme.labelMedium),
                              Text(
                                sales[i].items.map((it) => '${it.quantity}× ${it.productName}').join(', '),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: context.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(_currency.format(sales[i].totalAmount), style: context.textTheme.titleSmall),
                            if (sales[i].isPendingPayment)
                              Text(
                                'Debe ${_currency.format(sales[i].pendingBalance)}',
                                style: context.textTheme.labelSmall?.copyWith(color: context.colorScheme.error),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (i < sales.length - 1) Divider(height: 1, color: AppColor.divider(context)),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _CustomersListBody extends ConsumerStatefulWidget {
  const _CustomersListBody();

  @override
  ConsumerState<_CustomersListBody> createState() => _CustomersListBodyState();
}

class _CustomersListBodyState extends ConsumerState<_CustomersListBody> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(customerProvider);
    final query = _searchController.text.trim().toLowerCase();
    final filtered = query.isEmpty
        ? all
        : all.where((c) => c.name.toLowerCase().contains(query) || (c.phone ?? '').contains(query)).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (all.isNotEmpty) ...[
          TextField(
            controller: _searchController,
            decoration: const InputDecoration(
              hintText: 'Buscar por nombre o teléfono...',
              prefixIcon: Padding(padding: EdgeInsets.all(12), child: AppIcon(AppIcons.search, size: 18)),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        ButtonFormat(
          label: 'Agregar cliente',
          variant: ButtonFormatVariant.secondary,
          icon: AppIcon(AppIcons.add, size: 17, color: context.colorScheme.onSurface),
          isExpanded: true,
          onPressed: () async {
            final navigator = Navigator.of(context);
            final parentContext = navigator.context;
            navigator.pop();
            final created = await CustomersSheet.showForm(parentContext);
            if (created != null && parentContext.mounted) {
              SnackBarFormat().show(parentContext, 'Cliente "${created.name}" guardado.');
            }
          },
        ),
        const SizedBox(height: AppSpacing.sm),
        if (filtered.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Text(
              all.isEmpty ? 'Aún no tienes clientes frecuentes guardados.' : 'Sin resultados para "$query".',
              style: context.textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          )
        else
          for (var i = 0; i < filtered.length; i++) ...[
            Builder(
              builder: (_) {
                final customer = filtered[i];
                return InkWell(
                  borderRadius: AppSpacing.borderSmall,
                  onTap: () {
                    final parentContext = Navigator.of(context).context;
                    Navigator.pop(context);
                    CustomersSheet.showHistory(parentContext, customer);
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm, horizontal: AppSpacing.xxs),
                    child: Row(
                      children: [
                        AppIcon(AppIcons.user, size: 18, color: context.colorScheme.onSurfaceVariant),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(customer.name, style: context.textTheme.titleSmall),
                              if (customer.phone?.isNotEmpty == true)
                                Text(customer.phone!, style: context.textTheme.bodySmall),
                            ],
                          ),
                        ),
                        AppMoreMenu(
                            tooltip: 'Opciones de cliente',
                            size: 34,
                            onSelected: (val) async {
                              final parentContext = Navigator.of(context).context;
                              if (val == 'history') {
                                Navigator.pop(context);
                                await CustomersSheet.showHistory(parentContext, customer);
                              } else if (val == 'edit') {
                                Navigator.pop(context);
                                await CustomersSheet.showForm(parentContext, existing: customer);
                              } else if (val == 'delete' && customer.id != null) {
                                final notifier = ref.read(customerProvider.notifier);
                                Navigator.pop(context);
                                final ok = await DialogFormat.confirm(
                                  context: parentContext,
                                  title: 'Eliminar cliente',
                                  message: '¿Eliminar a "${customer.name}" de clientes frecuentes? Sus tickets anteriores se conservarán.',
                                  confirmLabel: 'Eliminar cliente',
                                  cancelLabel: 'Cancelar',
                                  isDanger: true,
                                );
                                if (ok == true) {
                                  final deleted = await notifier.deleteCustomer(customer.id!);
                                  if (parentContext.mounted) {
                                    SnackBarFormat().show(
                                      parentContext,
                                      deleted ? 'Cliente eliminado.' : 'No se pudo eliminar el cliente.',
                                      isError: !deleted,
                                    );
                                  }
                                }
                              }
                            },
                            items: const [
                              AppMoreMenuItem(value: 'history', label: 'Ver historial', icon: AppIcons.receipt),
                              AppMoreMenuItem(value: 'edit', label: 'Editar cliente', icon: AppIcons.edit),
                              AppMoreMenuItem(value: 'delete', label: 'Eliminar cliente', icon: AppIcons.delete, isDanger: true),
                            ],
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
            if (i < filtered.length - 1) Divider(height: 1, color: AppColor.divider(context)),
          ],
      ],
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _MiniStat({required this.label, required this.value, this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColor.tonalBg(context),
        borderRadius: AppSpacing.borderSmall,
        border: Border.all(color: AppColor.tonalBorder(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: context.textTheme.labelSmall),
          const SizedBox(height: 2),
          Text(value, style: context.textTheme.titleMedium?.copyWith(color: valueColor)),
        ],
      ),
    );
  }
}
