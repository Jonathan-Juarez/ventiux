import 'package:equatable/equatable.dart';

class SalePayment extends Equatable {
  final int? id;
  final int saleId;
  final double amount;
  final String paymentMethod;
  final DateTime dateTime;
  final String? note;
  final double feeAmount;

  const SalePayment({
    this.id,
    required this.saleId,
    required this.amount,
    required this.paymentMethod,
    required this.dateTime,
    this.note,
    this.feeAmount = 0.0,
  });

  @override
  List<Object?> get props => [id, saleId, amount, paymentMethod, dateTime, note, feeAmount];
}

class SaleItem extends Equatable {
  final int? id;
  final int? saleId;
  final int productId;
  final String productName;
  final int quantity;
  final double unitPrice;
  final double unitCost;
  final double subtotal;

  const SaleItem({
    this.id,
    this.saleId,
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.unitPrice,
    this.unitCost = 0.0,
    required this.subtotal,
  });

  @override
  List<Object?> get props => [id, saleId, productId, productName, quantity, unitPrice, unitCost, subtotal];
}

class Sale extends Equatable {
  final int? id;
  final int? eventId;
  final int? customerId;
  final String? customerName;
  final DateTime dateTime;
  final double totalAmount;
  final double discountAmount;
  final String? discountSummary;
  final double extraProfit;
  final String paymentMethod;
  final String status;
  final String? notes;
  final List<SaleItem> items;
  final List<SalePayment> payments;

  const Sale({
    this.id,
    this.eventId,
    this.customerId,
    this.customerName,
    required this.dateTime,
    required this.totalAmount,
    this.discountAmount = 0.0,
    this.discountSummary,
    this.extraProfit = 0.0,
    this.paymentMethod = 'Efectivo',
    this.status = 'Entregado',
    this.notes,
    this.items = const [],
    this.payments = const [],
  });

  bool get isApartado => status == 'Apartado';
  bool get isPedido => status == 'Pedido';
  double get totalPaid => payments.isNotEmpty
      ? payments.fold(0.0, (sum, p) => sum + p.amount)
      : (paymentMethod.toLowerCase() == 'pendiente' ? 0.0 : totalAmount);
  double get pendingBalance {
    final diff = totalAmount - totalPaid;
    return diff > 0.009 ? diff : 0.0;
  }
  bool get isFullyPaid => pendingBalance <= 0.009;
  bool get isPendingPayment => pendingBalance > 0.009;
  bool get isPaidApartado => isApartado && isFullyPaid;
  bool get hasPartialPayment => totalPaid > 0.009 && pendingBalance > 0.009;
  double get costOfGoodsSold => items.fold(0.0, (sum, i) => sum + (i.quantity * i.unitCost));

  @override
  List<Object?> get props => [id, eventId, customerId, customerName, dateTime, totalAmount, discountAmount, discountSummary, extraProfit, paymentMethod, status, notes, items, payments];
}
