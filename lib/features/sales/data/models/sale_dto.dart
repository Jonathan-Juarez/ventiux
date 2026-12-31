import '../../domain/entities/sale.dart';

class SalePaymentDto {
  final int? id;
  final int saleId;
  final double amount;
  final String paymentMethod;
  final DateTime dateTime;
  final String? note;
  final double feeAmount;

  const SalePaymentDto({
    this.id,
    required this.saleId,
    required this.amount,
    required this.paymentMethod,
    required this.dateTime,
    this.note,
    this.feeAmount = 0.0,
  });

  factory SalePaymentDto.fromMap(Map<String, dynamic> map) => SalePaymentDto(
        id: map['id'] as int?,
        saleId: (map['sale_id'] as num).toInt(),
        amount: (map['amount'] as num).toDouble(),
        paymentMethod: (map['payment_method'] as String?) ?? 'Efectivo',
        dateTime: DateTime.parse(map['date_time'] as String),
        note: map['note'] as String?,
        feeAmount: (map['fee_amount'] as num?)?.toDouble() ?? 0.0,
      );

  SalePayment toEntity() => SalePayment(
        id: id,
        saleId: saleId,
        amount: amount,
        paymentMethod: paymentMethod,
        dateTime: dateTime,
        note: note,
        feeAmount: feeAmount,
      );
}

class SaleItemDto {
  final int? id;
  final int? saleId;
  final int productId;
  final String productName;
  final int quantity;
  final double unitPrice;
  final double unitCost;
  final double subtotal;

  const SaleItemDto({
    this.id,
    this.saleId,
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.unitPrice,
    this.unitCost = 0.0,
    required this.subtotal,
  });

  factory SaleItemDto.fromMap(Map<String, dynamic> map) => SaleItemDto(
        id: map['id'] as int?,
        saleId: map['sale_id'] as int?,
        productId: (map['product_id'] as num).toInt(),
        productName: (map['product_name'] as String?) ?? '',
        quantity: (map['quantity'] as num).toInt(),
        unitPrice: (map['unit_price'] as num).toDouble(),
        unitCost: (map['unit_cost'] as num?)?.toDouble() ?? 0.0,
        subtotal: (map['subtotal'] as num).toDouble(),
      );

  SaleItem toEntity() => SaleItem(
        id: id,
        saleId: saleId,
        productId: productId,
        productName: productName,
        quantity: quantity,
        unitPrice: unitPrice,
        unitCost: unitCost,
        subtotal: subtotal,
      );
}

class SaleDto {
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
  final List<SaleItemDto> items;
  final List<SalePaymentDto> payments;

  const SaleDto({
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

  factory SaleDto.fromMap(
    Map<String, dynamic> map, {
    List<SaleItemDto> items = const [],
    List<SalePaymentDto> payments = const [],
  }) =>
      SaleDto(
        id: map['id'] as int?,
        eventId: map['event_id'] as int?,
        customerId: map['customer_id'] as int?,
        customerName: map['customer_name'] as String?,
        dateTime: DateTime.parse(map['date_time'] as String),
        totalAmount: (map['total_amount'] as num).toDouble(),
        discountAmount: (map['discount_amount'] as num?)?.toDouble() ?? 0.0,
        discountSummary: map['discount_summary'] as String?,
        extraProfit: (map['extra_profit'] as num?)?.toDouble() ?? 0.0,
        paymentMethod: (map['payment_method'] as String?) ?? 'Efectivo',
        status: (map['status'] as String?) ?? 'Entregado',
        notes: map['notes'] as String?,
        items: items,
        payments: payments,
      );

  Sale toEntity() => Sale(
        id: id,
        eventId: eventId,
        customerId: customerId,
        customerName: customerName,
        dateTime: dateTime,
        totalAmount: totalAmount,
        discountAmount: discountAmount,
        discountSummary: discountSummary,
        extraProfit: extraProfit,
        paymentMethod: paymentMethod,
        status: status,
        notes: notes,
        items: items.map((i) => i.toEntity()).toList(),
        payments: payments.map((p) => p.toEntity()).toList(),
      );
}
