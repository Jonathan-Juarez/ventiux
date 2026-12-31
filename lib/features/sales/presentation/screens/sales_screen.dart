import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/result/result.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_icon.dart';
import '../../../../core/widgets/controls/app_more_menu.dart';
import '../../../../core/widgets/display/badge_format.dart';
import '../../../../core/widgets/display/status_indicator.dart';
import '../../../../core/widgets/layout/container_format.dart';
import '../../../../core/widgets/layout/scaffold_format.dart';
import '../../../../core/widgets/overlays/bottom_sheet_format.dart';
import '../../../../core/widgets/overlays/dialog_format.dart';
import '../../../../core/widgets/overlays/snack_bar_format.dart';
import '../../../notifications/presentation/providers/notifications_provider.dart';
import '../../../notifications/presentation/screens/notifications_screen.dart';
import '../../../products/presentation/providers/product_riverpod.dart';
import '../../../settings/domain/entities/app_settings.dart';
import '../../../settings/presentation/providers/settings_provider.dart';
import '../../data/services/pdf_report_service.dart';
import '../../domain/entities/sale.dart';
import '../../domain/entities/sales_event.dart';
import '../providers/sale_di.dart';
import '../providers/sale_riverpod.dart';
import '../widgets/deliver_apartado_sheet.dart';
import '../widgets/edit_ticket_sheet.dart';
import '../widgets/event_comparison_sheet.dart';
import '../widgets/expenses_section_card.dart';
import '../widgets/financial_summary_card.dart';
import '../widgets/jornada_dialogs.dart';
import '../widgets/sale_ticket_card.dart';
import '../widgets/sale_ticket_receipt_sheet.dart';
import 'pdf_viewer_screen.dart';

// Vista de resumen financiero, gastos y registro de cobros por jornada
class SalesScreen extends ConsumerStatefulWidget {
  const SalesScreen({super.key});

  @override
  ConsumerState<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends ConsumerState<SalesScreen> {
  final _currencyFormatter = NumberFormat.currency(locale: 'es_MX', symbol: '\$');
  String _pedidoFilter = 'Todos';
  String _ticketFilter = 'Todos';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final notifier = ref.read(saleProvider.notifier);
      notifier.loadEvents().then((_) => notifier.loadSalesHistory());
    });
  }

  Future<void> _exportPdf() async {
    final saleState = ref.read(saleProvider);
    final currentEvent = saleState.selectedEvent;
    if (currentEvent == null) return;

    try {
      final bytes = await PdfReportService.generateEventReportPdf(
        event: currentEvent,
        sales: saleState.salesHistory,
        totalSales: saleState.totalGrossSales,
        collectedTotal: saleState.totalCollected,
        totalExpenses: saleState.totalExpenses,
        soldProductCosts: saleState.soldProductCosts,
        netProfit: saleState.netProfit,
        cashTotal: saleState.totalCash,
        cardTotal: saleState.totalCard,
        transferTotal: saleState.totalTransfer,
        pendingApartadosTotal: saleState.totalPendingApartados,
        businessName: ref.read(settingsProvider).businessName,
      );
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PdfViewerScreen(
            pdfBytes: bytes,
            title: 'Reporte: ${currentEvent.name}',
            fileName: 'Reporte_${currentEvent.name.replaceAll(' ', '_')}.pdf',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      SnackBarFormat().show(context, 'No se pudo generar el reporte PDF.', isError: true);
    }
  }

  Future<void> _confirmDeleteEvent(SalesEvent event) async {
    final saleState = ref.read(saleProvider);
    if (saleState.events.length <= 1) {
      await DialogFormat.info(
        context: context,
        title: 'No se puede eliminar',
        message: 'Debe existir al menos una jornada activa. Crea una nueva jornada antes de eliminar esta.',
        actionLabel: 'Entendido',
      );
      return;
    }

    final confirmed = await DialogFormat.confirm(
      context: context,
      title: 'Eliminar jornada',
      message: '¿Seguro que deseas eliminar "${event.name}"? Se borrarán sus gastos y tickets y se restituirá el stock vendido.',
      confirmLabel: 'Eliminar jornada',
      cancelLabel: 'Mantener',
      isDanger: true,
    );
    if (confirmed != true || !mounted || event.id == null) return;

    final ok = await ref.read(saleProvider.notifier).deleteEvent(event.id!);
    if (!mounted) return;
    if (ok) {
      await ref.read(productProvider.notifier).loadProducts();
      if (!mounted) return;
      syncAppNotifications(ref);
      SnackBarFormat().show(context, 'Jornada "${event.name}" eliminada y stock restituido.');
    }
  }

  Future<void> _toggleEventStatus(SalesEvent event) async {
    if (event.id == null) return;
    final nextActive = !event.isActive;
    if (!nextActive) {
      await JornadaDialogs.showCloseCashSheet(
        context: context,
        eventName: event.name,
        expectedCash: ref.read(saleProvider).totalCash,
        currencyFormatter: _currencyFormatter,
        onConfirm: (cashCounted) async {
          final ok = await ref.read(saleProvider.notifier).updateEvent(
                id: event.id!,
                name: event.name,
                description: event.description,
                date: event.createdAt,
                isActive: false,
                discountPercent: event.discountPercent,
                cashCounted: cashCounted,
                clearCashCounted: cashCounted == null,
              );
          if (!mounted) return;
          if (ok) SnackBarFormat().show(context, 'Jornada marcada como Finalizada.');
        },
      );
      return;
    }
    final confirmed = await DialogFormat.confirm(
      context: context,
      title: 'Reabrir jornada',
      message: '¿Deseas volver a marcar "${event.name}" como Activa para seguir cobrando?',
      confirmLabel: 'Reabrir jornada',
      cancelLabel: 'Cancelar',
    );
    if (confirmed != true || !mounted) return;
    final ok = await ref.read(saleProvider.notifier).updateEvent(
          id: event.id!,
          name: event.name,
          description: event.description,
          date: event.createdAt,
          isActive: true,
          discountPercent: event.discountPercent,
          clearCashCounted: true,
        );
    if (!mounted) return;
    if (ok) SnackBarFormat().show(context, 'Jornada marcada como Activa.');
  }

  Future<void> _confirmDeleteSale(Sale sale) async {
    final customer = sale.customerName?.isNotEmpty == true ? sale.customerName! : 'Cliente general';
    final confirmed = await DialogFormat.confirm(
      context: context,
      title: 'Eliminar ticket',
      message: '¿Deseas anular la venta de $customer por ${_currencyFormatter.format(sale.totalAmount)}? Los productos volverán al inventario.',
      confirmLabel: 'Eliminar ticket',
      cancelLabel: 'Mantener',
      isDanger: true,
    );
    if (confirmed != true || !mounted || sale.id == null) return;

    final ok = await ref.read(saleProvider.notifier).deleteSale(sale.id!);
    if (!mounted) return;
    if (ok) {
      await ref.read(productProvider.notifier).loadProducts();
      if (!mounted) return;
      syncAppNotifications(ref);
      SnackBarFormat().show(context, 'Ticket eliminado y stock restituido.');
    }
  }

  Future<void> _openEventComparison(SalesEvent currentEvent) async {
    final events = ref.read(saleProvider).events;
    final others = events.where((e) => e.id != currentEvent.id).toList();
    if (others.isEmpty) {
      SnackBarFormat().show(context, 'Necesitas otra jornada para comparar.');
      return;
    }
    final idx = events.indexWhere((e) => e.id == currentEvent.id);
    final initial = (idx >= 0 && idx + 1 < events.length) ? events[idx + 1] : others.first;
    await EventComparisonSheet.show(
      context: context,
      currentEvent: currentEvent,
      currentSales: ref.read(saleProvider).salesHistory,
      otherEvents: others,
      initialPrevious: initial,
      loadSalesForEvent: (id) async {
        final res = await ref.read(getSalesUseCaseProvider)(eventId: id);
        return switch (res) {
          Success(:final data) => data,
          Failure() => <Sale>[],
        };
      },
      currencyFormatter: _currencyFormatter,
    );
  }

  Future<void> _showOverduePendingSheet(List<Sale> overdue, int overdueDays) {
    final eventsById = {for (final e in ref.read(saleProvider).events) if (e.id != null) e.id!: e.name};
    final now = DateTime.now();
    return BottomSheetFormat.show(
      context: context,
      title: 'Pendientes por cobrar',
      subtitle: 'Apartados y abonos con $overdueDays o más días sin liquidar',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < overdue.length; i++) ...[
            Builder(
              builder: (_) {
                final sale = overdue[i];
                final days = now.difference(sale.dateTime).inDays;
                final customer = sale.customerName?.isNotEmpty == true ? sale.customerName! : 'Cliente general';
                final eventName = sale.eventId != null ? eventsById[sale.eventId!] : null;
                return InkWell(
                  borderRadius: AppSpacing.borderSmall,
                  onTap: () {
                    Navigator.pop(ctx);
                    DeliverApartadoSheet.show(
                      context: context,
                      sale: sale,
                      currencyFormatter: _currencyFormatter,
                      onConfirm: ({required amount, required paymentMethod, required markDelivered}) async {
                        if (sale.id == null) return;
                        final ok = await ref.read(saleProvider.notifier).addSalePayment(
                              saleId: sale.id!,
                              amount: amount,
                              paymentMethod: paymentMethod,
                              markDelivered: markDelivered,
                            );
                        if (ok && mounted) {
                          SnackBarFormat().show(
                            context,
                            markDelivered ? 'Pago registrado y apartado entregado.' : 'Abono registrado correctamente.',
                          );
                        }
                      },
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm, horizontal: AppSpacing.xxs),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(customer, style: ctx.textTheme.titleSmall),
                              Text(
                                '${eventName != null ? "$eventName · " : ""}Hace $days ${days == 1 ? "día" : "días"}',
                                style: ctx.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              _currencyFormatter.format(sale.pendingBalance),
                              style: ctx.textTheme.titleSmall?.copyWith(color: ctx.colorScheme.error),
                            ),
                            Text('Registrar abono', style: ctx.textTheme.labelSmall?.copyWith(color: ctx.colorScheme.primary)),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            if (i < overdue.length - 1) Divider(height: 1, color: AppColor.divider(ctx)),
          ],
        ],
      ),
    );
  }

  Future<void> _openNotifications() async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const NotificationsScreen()));
  }

  Widget _buildTicketCard(Sale sale, Map<int, int> stockById) {
    final canDeliver = !sale.isPedido ||
        sale.items.every((it) => (stockById[it.productId] ?? 0) >= it.quantity);
    final orderStatusDetail = sale.isPedido
        ? (canDeliver ? 'Listo para entregar' : 'Sin stock')
        : null;
    final orderDotOverride = sale.isPedido
        ? (canDeliver ? AppColor.activeDot(context) : AppColor.closedDot(context))
        : null;
    return SaleTicketCard(
      sale: sale,
      statusDetail: orderStatusDetail,
      statusColorOverride: orderDotOverride,
      canDeliver: canDeliver,
      stockByProductId: stockById,
      currencyFormatter: _currencyFormatter,
      onViewReceipt: () => SaleTicketReceiptSheet.show(
        context: context,
        sale: sale,
        currencyFormatter: _currencyFormatter,
        businessName: ref.read(settingsProvider).businessName,
        businessLogoPath: ref.read(settingsProvider).businessLogoPath,
      ),
      onRegisterPayment: () => DeliverApartadoSheet.show(
        context: context,
        sale: sale,
        currencyFormatter: _currencyFormatter,
        onConfirm: ({required amount, required paymentMethod, required markDelivered}) async {
          if (sale.id == null) return;
          final ok = await ref.read(saleProvider.notifier).addSalePayment(
                saleId: sale.id!,
                amount: amount,
                paymentMethod: paymentMethod,
                markDelivered: markDelivered,
              );
          if (ok && mounted) {
            syncAppNotifications(ref);
            SnackBarFormat().show(
              context,
              markDelivered ? 'Pago registrado y apartado entregado.' : 'Abono registrado correctamente.',
            );
          }
        },
      ),
      onMarkDelivered: () async {
        if (sale.id == null) return;
        final ok = await ref.read(saleProvider.notifier).updateSaleStatus(
              sale.id!,
              'Entregado',
              paymentMethod: sale.paymentMethod,
            );
        if (!mounted) return;
        if (ok) {
          if (sale.isPedido) await ref.read(productProvider.notifier).loadProducts();
          if (mounted) {
            syncAppNotifications(ref);
            SnackBarFormat().show(
              context,
              sale.isPedido ? 'Pedido marcado como entregado.' : 'Apartado marcado como entregado.',
            );
          }
        } else {
          SnackBarFormat().show(
            context,
            ref.read(saleProvider).errorMessage ?? 'No se pudo marcar como entregado.',
            isError: true,
          );
        }
      },
      onEdit: () => EditTicketSheet.show(
        context: context,
        sale: sale,
        currencyFormatter: _currencyFormatter,
        onSaved: () async {
          await ref.read(productProvider.notifier).loadProducts();
          if (mounted) {
            syncAppNotifications(ref);
            SnackBarFormat().show(context, 'Venta actualizada y stock ajustado.');
          }
        },
      ),
      onDelete: () => _confirmDeleteSale(sale),
    );
  }

  @override
  Widget build(BuildContext context) {
    final saleState = ref.watch(saleProvider);
    final overdueSales = ref.watch(overduePendingSalesProvider).asData?.value ?? const <Sale>[];
    final unreadCount = ref.watch(notificationsProvider.select((list) => list.where((n) => !n.isRead).length));
    final currentEvent = saleState.selectedEvent;
    final allSales = saleState.salesHistory;
    final productsById = ref.watch(productProvider).productsById;
    final stockById = {for (final e in productsById.entries) e.key: e.value.stock};
    final pedidoSales = allSales.where((s) => s.isPedido).toList();
    final readyPedidoSales = pedidoSales
        .where((s) => s.items.every((it) => (stockById[it.productId] ?? 0) >= it.quantity))
        .toList();
    final outOfStockPedidoSales = pedidoSales
        .where((s) => s.items.any((it) => (stockById[it.productId] ?? 0) < it.quantity))
        .toList();
    final filteredPedidos = switch (_pedidoFilter) {
      'Listos' => readyPedidoSales,
      'Sin stock' => outOfStockPedidoSales,
      _ => pedidoSales,
    };
    final recordSales = allSales.where((s) => !s.isPedido).toList();
    final apartadoRecordCount = recordSales.where((s) => s.isApartado).length;
    final deliveredRecordCount = recordSales.where((s) => !s.isApartado).length;
    final sales = switch (_ticketFilter) {
      'Apartados' => recordSales.where((s) => s.isApartado).toList(),
      'Entregados' => recordSales.where((s) => !s.isApartado).toList(),
      _ => recordSales,
    };
    final bottomClearance = ScaffoldFormat.bottomPadding(context);

    return ScaffoldFormat(
      title: Text('Jornada', style: context.textTheme.titleLarge),
      actions: [
        BadgeFormat.bell(
          count: unreadCount,
          onPressed: _openNotifications,
        ),
        if (currentEvent != null)
          IconButton(
            tooltip: 'Exportar reporte PDF',
            onPressed: _exportPdf,
            icon: const AppIcon(AppIcons.pdf, size: 21),
          ),
        Padding(
          padding: const EdgeInsets.only(right: AppSpacing.xs),
          child: TextButton.icon(
            style: TextButton.styleFrom(
              backgroundColor: AppColor.tonalBg(context),
              foregroundColor: context.colorScheme.onSurface,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 6),
              shape: RoundedRectangleBorder(
                borderRadius: AppSpacing.borderPill,
                side: BorderSide(color: AppColor.tonalBorder(context)),
              ),
            ),
            icon: AppIcon(AppIcons.add, size: 17, color: context.colorScheme.onSurface),
            label: const Text('Jornada'),
            onPressed: () {
              final minStock = ref.read(settingsProvider).defaultMinStock;
              final lowStock = ref
                  .read(productProvider)
                  .products
                  .where((p) => p.stock <= minStock)
                  .map((p) => '${p.name} (${p.stock})')
                  .toList();
              JornadaDialogs.showJornadaFormSheet(
                context: context,
                lowStockProductNames: lowStock,
                onSave: ({required name, description, required date, required isActive, required discountPercent}) async {
                  await ref.read(saleProvider.notifier).createEvent(
                        name: name,
                        description: description,
                        date: date,
                        isActive: isActive,
                        discountPercent: discountPercent,
                      );
                },
              );
            },
          ),
        ),
      ],
      body: RefreshIndicator(
        onRefresh: () async {
          await ref.read(saleProvider.notifier).loadEvents();
          await ref.read(saleProvider.notifier).loadSalesHistory();
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.xs, AppSpacing.md, AppSpacing.xxs),
                child: Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        initialValue: currentEvent?.id,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Jornada'),
                        items: saleState.events.map((ev) {
                          final dateStr = DateFormat('dd/MM/yyyy', 'es').format(ev.createdAt);
                          return DropdownMenuItem<int>(
                            value: ev.id,
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${ev.name} · $dateStr',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: context.textTheme.bodyMedium,
                                  ),
                                ),
                                StatusIndicator(
                                  label: ev.isActive ? 'Activa' : 'Finalizada',
                                  dotColor: ev.isActive ? AppColor.activeDot(context) : AppColor.closedDot(context),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                        onChanged: (newId) {
                          if (newId == null) return;
                          final selected = saleState.events.firstWhere((e) => e.id == newId);
                          ref.read(saleProvider.notifier).setSelectedEvent(selected);
                        },
                      ),
                    ),
                    if (currentEvent != null) ...[
                      const SizedBox(width: AppSpacing.xs),
                      AppMoreMenu(
                        tooltip: 'Opciones de jornada',
                        size: 38,
                        backgroundColor: AppColor.tonalBg(context),
                        onSelected: (val) {
                          if (val == 'toggle') {
                            _toggleEventStatus(currentEvent);
                          } else if (val == 'edit') {
                            JornadaDialogs.showJornadaFormSheet(
                              context: context,
                              existingEvent: currentEvent,
                              onSave: ({required name, description, required date, required isActive, required discountPercent}) async {
                                if (currentEvent.id == null) return;
                                final closingNow = currentEvent.isActive && !isActive;
                                if (closingNow) {
                                  await JornadaDialogs.showCloseCashSheet(
                                    context: context,
                                    eventName: name,
                                    expectedCash: ref.read(saleProvider).totalCash,
                                    currencyFormatter: _currencyFormatter,
                                    onConfirm: (cashCounted) async {
                                      final ok = await ref.read(saleProvider.notifier).updateEvent(
                                            id: currentEvent.id!,
                                            name: name,
                                            description: description,
                                            date: date,
                                            isActive: false,
                                            discountPercent: discountPercent,
                                            cashCounted: cashCounted,
                                            clearCashCounted: cashCounted == null,
                                          );
                                      if (context.mounted && ok) {
                                        SnackBarFormat().show(context, 'Jornada marcada como Finalizada.');
                                      }
                                    },
                                  );
                                  return;
                                }
                                final ok = await ref.read(saleProvider.notifier).updateEvent(
                                      id: currentEvent.id!,
                                      name: name,
                                      description: description,
                                      date: date,
                                      isActive: isActive,
                                      discountPercent: discountPercent,
                                      clearCashCounted: isActive,
                                    );
                                if (!context.mounted) return;
                                if (ok) {
                                  SnackBarFormat().show(context, 'Jornada actualizada.');
                                }
                              },
                            );
                          } else if (val == 'compare') {
                            _openEventComparison(currentEvent);
                          } else if (val == 'delete') {
                            _confirmDeleteEvent(currentEvent);
                          }
                        },
                        items: [
                          AppMoreMenuItem(
                            value: 'toggle',
                            label: currentEvent.isActive ? 'Finalizar jornada' : 'Reabrir jornada',
                            icon: currentEvent.isActive ? AppIcons.lock : AppIcons.check,
                          ),
                          if (saleState.events.length >= 2)
                            const AppMoreMenuItem(value: 'compare', label: 'Comparar jornadas', icon: AppIcons.sales),
                          const AppMoreMenuItem(value: 'edit', label: 'Editar jornada', icon: AppIcons.edit),
                          const AppMoreMenuItem(value: 'delete', label: 'Eliminar jornada', icon: AppIcons.delete, isDanger: true),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (currentEvent?.description != null && currentEvent!.description!.isNotEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xxs),
                  child: Text(currentEvent.description!, style: context.textTheme.bodySmall),
                ),
              ),
            SliverToBoxAdapter(
              child: FinancialSummaryCard(
                isActive: currentEvent?.isActive ?? true,
                collectedTotal: saleState.totalCollected,
                grossSales: saleState.totalGrossSales,
                expenses: saleState.totalExpenses,
                netProfit: saleState.netProfit,
                extraProfitTotal: saleState.totalExtraProfit,
                cashTotal: saleState.totalCash,
                cardTotal: saleState.totalCard,
                transferTotal: saleState.totalTransfer,
                pendingApartadosTotal: saleState.totalPendingApartados,
                pendingApartadosCount: saleState.pendingApartadosCount,
                cashCounted: currentEvent?.cashCounted,
                currencyFormatter: _currencyFormatter,
                onToggleStatus: currentEvent != null ? () => _toggleEventStatus(currentEvent) : null,
                onTapInvestment: () => InvestmentSheet.show(
                  context: context,
                  currencyFormatter: _currencyFormatter,
                  onAddExpense: () => JornadaDialogs.showExpenseFormSheet(
                    context: context,
                    onSave: (desc, amount) async {
                      await ref.read(saleProvider.notifier).addExpense(desc, amount);
                    },
                  ),
                  onEditExpense: (expense) => JornadaDialogs.showExpenseFormSheet(
                    context: context,
                    existingExpense: expense,
                    onSave: (desc, amount) async {
                      await ref.read(saleProvider.notifier).updateExpense(
                            EventExpense(
                              id: expense.id,
                              eventId: expense.eventId,
                              description: desc,
                              amount: amount,
                              dateTime: expense.dateTime,
                            ),
                          );
                    },
                  ),
                ),
              ),
            ),
            if (pedidoSales.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.md, AppSpacing.md, AppSpacing.xs),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Pedidos', style: context.textTheme.titleMedium),
                          Text('${filteredPedidos.length} ${filteredPedidos.length == 1 ? "pedido" : "pedidos"}', style: context.textTheme.labelMedium),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (final (key, label, count) in [
                              ('Todos', 'Todos', pedidoSales.length),
                              ('Listos', 'Listos', readyPedidoSales.length),
                              ('Sin stock', 'Sin stock', outOfStockPedidoSales.length),
                            ]) ...[
                              _FilterChipWithBadge(
                                label: label,
                                count: count,
                                selected: _pedidoFilter == key,
                                onTap: () => setState(() => _pedidoFilter = key),
                              ),
                              const SizedBox(width: AppSpacing.xs),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (filteredPedidos.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                    child: Center(
                      child: Text(
                        _pedidoFilter == 'Listos' ? 'No hay pedidos listos para entregar' : 'No hay pedidos sin stock',
                        style: context.textTheme.bodySmall,
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                  sliver: SliverList.separated(
                    itemCount: filteredPedidos.length,
                    separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
                    itemBuilder: (_, index) => _buildTicketCard(filteredPedidos[index], stockById),
                  ),
                ),
            ],
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.md, AppSpacing.md, AppSpacing.xs),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Registro de cobros', style: context.textTheme.titleMedium),
                        Text('${sales.length} ${sales.length == 1 ? "ticket" : "tickets"}', style: context.textTheme.labelMedium),
                      ],
                    ),
                    if (overdueSales.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Builder(
                        builder: (context) {
                          const overdueDays = AppSettings.overdueApartadoDays;
                          return ContainerFormat(
                            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
                            onTap: () => _showOverduePendingSheet(overdueSales, overdueDays),
                            child: Row(
                              children: [
                                AppIcon(AppIcons.clock, size: 17, color: context.colorScheme.error),
                                const SizedBox(width: AppSpacing.xs),
                                Expanded(
                                  child: Text(
                                    '${overdueSales.length} ${overdueSales.length == 1 ? "pendiente" : "pendientes"} con +$overdueDays días · ${_currencyFormatter.format(overdueSales.fold(0.0, (s, e) => s + e.pendingBalance))}',
                                    style: context.textTheme.labelMedium?.copyWith(color: context.colorScheme.error),
                                  ),
                                ),
                                Text('Cobrar', style: context.textTheme.labelMedium?.copyWith(color: context.colorScheme.primary)),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                    if (recordSales.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xs),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (final (key, label, count) in [
                              ('Todos', 'Todos', recordSales.length),
                              ('Apartados', 'Apartados', apartadoRecordCount),
                              ('Entregados', 'Entregados', deliveredRecordCount),
                            ]) ...[
                              _FilterChipWithBadge(
                                label: label,
                                count: count,
                                selected: _ticketFilter == key,
                                onTap: () => setState(() => _ticketFilter = key),
                              ),
                              const SizedBox(width: AppSpacing.xs),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (saleState.isLoading)
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                sliver: SliverList.separated(
                  itemCount: 3,
                  separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
                  itemBuilder: (_, _) => ContainerFormat(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(height: 14, width: 150, decoration: BoxDecoration(color: AppColor.tonalBg(context), borderRadius: AppSpacing.borderSmall)),
                        const SizedBox(height: 8),
                        Container(height: 10, width: 90, decoration: BoxDecoration(color: AppColor.tonalBg(context), borderRadius: AppSpacing.borderSmall)),
                      ],
                    ),
                  ),
                ),
              )
            else if (sales.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
                  child: Center(
                    child: Column(
                      children: [
                        AppIcon(AppIcons.receipt, size: 42, color: context.colorScheme.onSurfaceVariant),
                        const SizedBox(height: AppSpacing.xs),
                        Text('No hay cobros en esta jornada', style: context.textTheme.bodySmall),
                      ],
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                sliver: SliverList.separated(
                  itemCount: sales.length,
                  separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
                  itemBuilder: (_, index) => _buildTicketCard(sales[index], stockById),
                ),
              ),
            SliverToBoxAdapter(child: SizedBox(height: bottomClearance)),
          ],
        ),
      ),
    );
  }
}

class _FilterChipWithBadge extends StatelessWidget {
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChipWithBadge({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label),
          const SizedBox(width: 6),
          BadgeFormat.count(count: count, selected: selected),
        ],
      ),
      selected: selected,
      showCheckmark: false,
      selectedColor: context.colorScheme.onSurface,
      labelStyle: TextStyle(
        color: selected ? context.colorScheme.surface : context.colorScheme.onSurface,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
      backgroundColor: AppColor.tonalBg(context),
      side: BorderSide(color: AppColor.tonalBorder(context)),
      onSelected: (val) {
        if (val) onTap();
      },
    );
  }
}
