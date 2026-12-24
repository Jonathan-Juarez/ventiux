import 'sale.dart';
import 'sales_event.dart';

// Filtra ventas con saldo pendiente cuya antigüedad sea mayor o igual a minDays
List<Sale> filterOverduePendingSales(List<Sale> sales, {int minDays = 3, DateTime? now}) {
  final ref = now ?? DateTime.now();
  return sales
      .where((s) => s.isPendingPayment && ref.difference(s.dateTime).inDays >= minDays)
      .toList()
    ..sort((a, b) => a.dateTime.compareTo(b.dateTime));
}

class ProductPerformance {
  final String productName;
  final int quantitySold;
  final double revenue;
  final double profit;

  const ProductPerformance({
    required this.productName,
    required this.quantitySold,
    required this.revenue,
    required this.profit,
  });
}

class EventComparison {
  final SalesEvent currentEvent;
  final SalesEvent previousEvent;
  final double currentCollected;
  final double previousCollected;
  final double currentExpenses;
  final double previousExpenses;
  final double currentProfit;
  final double previousProfit;
  final double currentDiscounts;
  final double previousDiscounts;
  final double currentCash;
  final double previousCash;
  final double currentCard;
  final double previousCard;
  final double currentTransfer;
  final double previousTransfer;
  final int currentTickets;
  final int previousTickets;
  final int currentUnits;
  final int previousUnits;
  final ProductPerformance? topByQuantity;
  final ProductPerformance? topByProfit;
  final List<ProductPerformance> topProducts;

  const EventComparison({
    required this.currentEvent,
    required this.previousEvent,
    required this.currentCollected,
    required this.previousCollected,
    required this.currentExpenses,
    required this.previousExpenses,
    required this.currentProfit,
    required this.previousProfit,
    required this.currentDiscounts,
    required this.previousDiscounts,
    required this.currentCash,
    required this.previousCash,
    required this.currentCard,
    required this.previousCard,
    required this.currentTransfer,
    required this.previousTransfer,
    required this.currentTickets,
    required this.previousTickets,
    required this.currentUnits,
    required this.previousUnits,
    this.topByQuantity,
    this.topByProfit,
    this.topProducts = const [],
  });

  double get collectedDelta => currentCollected - previousCollected;
  double? get collectedDeltaPercent =>
      previousCollected > 0 ? (collectedDelta / previousCollected) * 100 : null;
  double get expensesDelta => currentExpenses - previousExpenses;
  double get profitDelta => currentProfit - previousProfit;
  double get currentAvgTicket => currentTickets > 0 ? currentCollected / currentTickets : 0.0;
  double get previousAvgTicket => previousTickets > 0 ? previousCollected / previousTickets : 0.0;
  double get avgTicketDelta => currentAvgTicket - previousAvgTicket;
}

double _sumMethod(List<Sale> sales, String method) {
  final target = method.toLowerCase();
  var total = 0.0;
  for (final s in sales) {
    if (s.payments.isNotEmpty) {
      for (final p in s.payments) {
        if (p.paymentMethod.toLowerCase() == target) total += p.amount;
      }
    } else if (s.paymentMethod.toLowerCase() == target) {
      total += s.totalAmount;
    }
  }
  return total;
}

// Compara la jornada actual contra la elegida incluyendo métodos, ticket promedio y top productos
EventComparison compareEvents({
  required SalesEvent currentEvent,
  required List<Sale> currentSales,
  required SalesEvent previousEvent,
  required List<Sale> previousSales,
}) {
  double collected(List<Sale> list) => list.fold(0.0, (s, e) => s + e.totalPaid);
  double productCost(List<Sale> list) => list.fold(0.0, (s, e) => s + e.costOfGoodsSold);
  double discounts(List<Sale> list) => list.fold(0.0, (s, e) => s + e.discountAmount);
  int units(List<Sale> list) => list.fold(0, (s, e) => s + e.items.fold(0, (a, i) => a + i.quantity));

  final curCollected = collected(currentSales);
  final prevCollected = collected(previousSales);
  final curExpenses = currentEvent.totalExpenses + productCost(currentSales);
  final prevExpenses = previousEvent.totalExpenses + productCost(previousSales);

  final byProduct = <int, ({String name, int qty, double rev, double profit})>{};
  for (final sale in currentSales) {
    for (final item in sale.items) {
      final prev = byProduct[item.productId];
      final itemProfit = item.subtotal - (item.unitCost * item.quantity);
      byProduct[item.productId] = (
        name: item.productName,
        qty: (prev?.qty ?? 0) + item.quantity,
        rev: (prev?.rev ?? 0.0) + item.subtotal,
        profit: (prev?.profit ?? 0.0) + itemProfit,
      );
    }
  }

  final performances = byProduct.values
      .map((e) => ProductPerformance(productName: e.name, quantitySold: e.qty, revenue: e.rev, profit: e.profit))
      .toList()
    ..sort((a, b) => b.quantitySold.compareTo(a.quantitySold));

  ProductPerformance? topQty;
  ProductPerformance? topProfit;
  if (performances.isNotEmpty) {
    topQty = performances.first;
    topProfit = performances.reduce((a, b) => a.profit >= b.profit ? a : b);
  }

  return EventComparison(
    currentEvent: currentEvent,
    previousEvent: previousEvent,
    currentCollected: curCollected,
    previousCollected: prevCollected,
    currentExpenses: curExpenses,
    previousExpenses: prevExpenses,
    currentProfit: curCollected - curExpenses,
    previousProfit: prevCollected - prevExpenses,
    currentDiscounts: discounts(currentSales),
    previousDiscounts: discounts(previousSales),
    currentCash: _sumMethod(currentSales, 'Efectivo'),
    previousCash: _sumMethod(previousSales, 'Efectivo'),
    currentCard: _sumMethod(currentSales, 'Tarjeta'),
    previousCard: _sumMethod(previousSales, 'Tarjeta'),
    currentTransfer: _sumMethod(currentSales, 'Transferencia'),
    previousTransfer: _sumMethod(previousSales, 'Transferencia'),
    currentTickets: currentSales.length,
    previousTickets: previousSales.length,
    currentUnits: units(currentSales),
    previousUnits: units(previousSales),
    topByQuantity: topQty,
    topByProfit: topProfit,
    topProducts: performances.take(3).toList(),
  );
}

class OrderShortage {
  final int productId;
  final String productName;
  final int ordered;
  final int inStock;

  const OrderShortage({
    required this.productId,
    required this.productName,
    required this.ordered,
    required this.inStock,
  });

  int get missing => ordered > inStock ? ordered - inStock : 0;
}

// Calcula cuántos productos faltan por surtir comparando los pedidos contra el stock actual
List<OrderShortage> calculateOrderShortages(List<Sale> sales, Map<int, int> stockByProductId) {
  final byProduct = <int, ({String name, int ordered})>{};
  for (final s in sales.where((e) => e.isPedido)) {
    for (final item in s.items) {
      final prev = byProduct[item.productId];
      byProduct[item.productId] = (
        name: item.productName,
        ordered: (prev?.ordered ?? 0) + item.quantity,
      );
    }
  }
  return byProduct.entries
      .map((e) => OrderShortage(
            productId: e.key,
            productName: e.value.name,
            ordered: e.value.ordered,
            inStock: stockByProductId[e.key] ?? 0,
          ))
      .toList()
    ..sort((a, b) => b.missing.compareTo(a.missing));
}

// Calcula los próximos múltiplos futuros de intervalDays conservando la hora original del cobro
List<({DateTime scheduledAt, int daysElapsed})> nextDebtReminderDates(
  DateTime saleDate, {
  int intervalDays = 3,
  int count = 4,
  DateTime? now,
}) {
  final ref = now ?? DateTime.now();
  var k = 1;
  while (!saleDate.add(Duration(days: k * intervalDays)).isAfter(ref)) {
    k++;
  }
  return [
    for (var i = 0; i < count; i++)
      (
        scheduledAt: saleDate.add(Duration(days: (k + i) * intervalDays)),
        daysElapsed: (k + i) * intervalDays,
      ),
  ];
}
