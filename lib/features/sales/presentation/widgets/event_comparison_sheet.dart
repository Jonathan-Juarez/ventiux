import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/overlays/bottom_sheet_format.dart';
import '../../domain/entities/sale.dart';
import '../../domain/entities/sales_event.dart';
import '../../domain/entities/sales_insights.dart';

// Hoja comparativa completa entre la jornada actual y otra seleccionada
class EventComparisonSheet {
  static Future<void> show({
    required BuildContext context,
    required SalesEvent currentEvent,
    required List<Sale> currentSales,
    required List<SalesEvent> otherEvents,
    required SalesEvent initialPrevious,
    required Future<List<Sale>> Function(int eventId) loadSalesForEvent,
    required NumberFormat currencyFormatter,
  }) {
    return BottomSheetFormat.show(
      context: context,
      title: 'Comparativa de jornadas',
      subtitle: 'Compara ${currentEvent.name} contra otra jornada',
      builder: (_) => _ComparisonBody(
        currentEvent: currentEvent,
        currentSales: currentSales,
        otherEvents: otherEvents,
        initialPrevious: initialPrevious,
        loadSalesForEvent: loadSalesForEvent,
        currencyFormatter: currencyFormatter,
      ),
    );
  }
}

class _ComparisonBody extends StatefulWidget {
  final SalesEvent currentEvent;
  final List<Sale> currentSales;
  final List<SalesEvent> otherEvents;
  final SalesEvent initialPrevious;
  final Future<List<Sale>> Function(int eventId) loadSalesForEvent;
  final NumberFormat currencyFormatter;

  const _ComparisonBody({
    required this.currentEvent,
    required this.currentSales,
    required this.otherEvents,
    required this.initialPrevious,
    required this.loadSalesForEvent,
    required this.currencyFormatter,
  });

  @override
  State<_ComparisonBody> createState() => _ComparisonBodyState();
}

class _ComparisonBodyState extends State<_ComparisonBody> {
  late SalesEvent _selectedPrevious;
  EventComparison? _comparison;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _selectedPrevious = widget.initialPrevious;
    _load(_selectedPrevious);
  }

  Future<void> _load(SalesEvent target) async {
    setState(() {
      _selectedPrevious = target;
      _loading = true;
    });
    final prevSales = target.id != null ? await widget.loadSalesForEvent(target.id!) : const <Sale>[];
    if (!mounted) return;
    setState(() {
      _comparison = compareEvents(
        currentEvent: widget.currentEvent,
        currentSales: widget.currentSales,
        previousEvent: target,
        previousSales: prevSales,
      );
      _loading = false;
    });
  }

  String _signedMoney(double value) =>
      '${value >= 0 ? "+" : "-"}${widget.currencyFormatter.format(value.abs())}';

  @override
  Widget build(BuildContext context) {
    final cmp = _comparison;
    final pct = cmp?.collectedDeltaPercent;
    final pctLabel = pct == null ? '' : ' (${pct >= 0 ? "+" : ""}${pct.toStringAsFixed(0)}%)';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Comparar contra', style: context.textTheme.labelMedium),
        const SizedBox(height: AppSpacing.xxs),
        DropdownButtonFormField<int>(
          initialValue: _selectedPrevious.id,
          isExpanded: true,
          items: [
            for (final ev in widget.otherEvents)
              if (ev.id != null)
                DropdownMenuItem(
                  value: ev.id,
                  child: Text(ev.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
          ],
          onChanged: (id) {
            final match = widget.otherEvents.where((e) => e.id == id).firstOrNull;
            if (match != null && match.id != _selectedPrevious.id) _load(match);
          },
        ),
        const SizedBox(height: AppSpacing.md),
        if (_loading || cmp == null)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
          )
        else ...[
          _MetricComparisonRow(
            label: 'Total cobrado',
            current: widget.currencyFormatter.format(cmp.currentCollected),
            previous: widget.currencyFormatter.format(cmp.previousCollected),
            delta: '${_signedMoney(cmp.collectedDelta)}$pctLabel',
            isPositive: cmp.collectedDelta >= 0,
          ),
          Divider(height: AppSpacing.md, color: AppColor.divider(context)),
          _MetricComparisonRow(
            label: 'Utilidad neta',
            current: widget.currencyFormatter.format(cmp.currentProfit),
            previous: widget.currencyFormatter.format(cmp.previousProfit),
            delta: _signedMoney(cmp.profitDelta),
            isPositive: cmp.profitDelta >= 0,
          ),
          Divider(height: AppSpacing.md, color: AppColor.divider(context)),
          _MetricComparisonRow(
            label: 'Inversión y gastos',
            current: widget.currencyFormatter.format(cmp.currentExpenses),
            previous: widget.currencyFormatter.format(cmp.previousExpenses),
            delta: _signedMoney(cmp.expensesDelta),
            isPositive: cmp.expensesDelta <= 0,
          ),
          Divider(height: AppSpacing.md, color: AppColor.divider(context)),
          _MetricComparisonRow(
            label: 'Ticket promedio',
            current: widget.currencyFormatter.format(cmp.currentAvgTicket),
            previous: widget.currencyFormatter.format(cmp.previousAvgTicket),
            delta: _signedMoney(cmp.avgTicketDelta),
            isPositive: cmp.avgTicketDelta >= 0,
          ),
          Divider(height: AppSpacing.md, color: AppColor.divider(context)),
          _MetricComparisonRow(
            label: 'Tickets y unidades',
            current: '${cmp.currentTickets} ${cmp.currentTickets == 1 ? "ticket" : "tickets"} · ${cmp.currentUnits} ${cmp.currentUnits == 1 ? "unidad" : "unidades"}',
            previous: '${cmp.previousTickets} ${cmp.previousTickets == 1 ? "ticket" : "tickets"} · ${cmp.previousUnits} ${cmp.previousUnits == 1 ? "unidad" : "unidades"}',
            delta: '${cmp.currentTickets - cmp.previousTickets >= 0 ? "+" : ""}${cmp.currentTickets - cmp.previousTickets}',
            isPositive: cmp.currentTickets >= cmp.previousTickets,
          ),
          if (cmp.currentDiscounts > 0 || cmp.previousDiscounts > 0) ...[
            Divider(height: AppSpacing.md, color: AppColor.divider(context)),
            _MetricComparisonRow(
              label: 'Descuentos otorgados',
              current: widget.currencyFormatter.format(cmp.currentDiscounts),
              previous: widget.currencyFormatter.format(cmp.previousDiscounts),
              delta: _signedMoney(cmp.currentDiscounts - cmp.previousDiscounts),
              isPositive: cmp.currentDiscounts <= cmp.previousDiscounts,
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Text('Por método de pago', style: context.textTheme.titleSmall),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              Expanded(
                child: _MethodCompareBox(
                  label: 'Efectivo',
                  current: widget.currencyFormatter.format(cmp.currentCash),
                  previous: widget.currencyFormatter.format(cmp.previousCash),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: _MethodCompareBox(
                  label: 'Tarjeta',
                  current: widget.currencyFormatter.format(cmp.currentCard),
                  previous: widget.currencyFormatter.format(cmp.previousCard),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: _MethodCompareBox(
                  label: 'Transf.',
                  current: widget.currencyFormatter.format(cmp.currentTransfer),
                  previous: widget.currencyFormatter.format(cmp.previousTransfer),
                ),
              ),
            ],
          ),
          if (cmp.topProducts.isNotEmpty || cmp.topByProfit != null) ...[
            const SizedBox(height: AppSpacing.md),
            Text('Productos destacados', style: context.textTheme.titleSmall),
            const SizedBox(height: AppSpacing.xs),
            if (cmp.topByProfit != null)
              _HighlightTile(
                label: 'Mayor utilidad',
                name: cmp.topByProfit!.productName,
                detail: 'Ganancia: ${widget.currencyFormatter.format(cmp.topByProfit!.profit)}',
              ),
            for (var i = 0; i < cmp.topProducts.length; i++) ...[
              const SizedBox(height: AppSpacing.xs),
              _HighlightTile(
                label: 'Top #${i + 1} más vendido',
                name: cmp.topProducts[i].productName,
                detail: '${cmp.topProducts[i].quantitySold} ${cmp.topProducts[i].quantitySold == 1 ? "unidad" : "unidades"} · ${widget.currencyFormatter.format(cmp.topProducts[i].revenue)}',
              ),
            ],
          ],
        ],
      ],
    );
  }
}

class _MetricComparisonRow extends StatelessWidget {
  final String label;
  final String current;
  final String previous;
  final String delta;
  final bool isPositive;

  const _MetricComparisonRow({
    required this.label,
    required this.current,
    required this.previous,
    required this.delta,
    required this.isPositive,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: context.textTheme.labelMedium),
              const SizedBox(height: 2),
              Text(current, style: context.textTheme.titleMedium),
              Text('Antes: $previous', style: context.textTheme.bodySmall),
            ],
          ),
        ),
        Text(
          delta,
          style: context.textTheme.titleSmall?.copyWith(
            color: isPositive ? context.colorScheme.primary : context.colorScheme.error,
          ),
        ),
      ],
    );
  }
}

class _MethodCompareBox extends StatelessWidget {
  final String label;
  final String current;
  final String previous;

  const _MethodCompareBox({required this.label, required this.current, required this.previous});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs, vertical: AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColor.tonalBg(context),
        borderRadius: AppSpacing.borderSmall,
        border: Border.all(color: AppColor.tonalBorder(context)),
      ),
      child: Column(
        children: [
          Text(label, style: context.textTheme.labelSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 2),
          Text(current, style: context.textTheme.labelLarge?.copyWith(fontSize: 12), maxLines: 1, overflow: TextOverflow.ellipsis),
          Text(previous, style: context.textTheme.bodySmall?.copyWith(fontSize: 10), maxLines: 1, overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }
}

class _HighlightTile extends StatelessWidget {
  final String label;
  final String name;
  final String detail;

  const _HighlightTile({required this.label, required this.name, required this.detail});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColor.tonalBg(context),
        borderRadius: AppSpacing.borderSmall,
        border: Border.all(color: AppColor.tonalBorder(context)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: context.textTheme.labelSmall),
                Text(name, style: context.textTheme.titleSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          Text(detail, style: context.textTheme.labelMedium?.copyWith(color: context.colorScheme.primary)),
        ],
      ),
    );
  }
}
