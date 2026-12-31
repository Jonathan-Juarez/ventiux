import '../../../../core/result/result.dart';
import '../../domain/entities/cart_item.dart';
import '../../domain/entities/sale.dart';
import '../../domain/entities/sales_event.dart';
import '../../domain/repositories/i_sale_repository.dart';
import '../models/sales_event_dto.dart';
import '../sources/sale_local_datasource.dart';

class SaleRepositoryImpl implements ISaleRepository {
  final SaleLocalDataSource _localDataSource;
  const SaleRepositoryImpl(this._localDataSource);

  @override
  Future<Result<List<SalesEvent>>> getEvents() async {
    final result = await _localDataSource.getEvents();
    return switch (result) {
      Success(:final data) => Success(data.map((e) => e.toEntity()).toList()),
      Failure(:final message) => Failure(message),
    };
  }

  @override
  Future<Result<int>> createEvent(SalesEvent event) =>
      _localDataSource.createEvent(SalesEventDto.fromEntity(event));

  @override
  Future<Result<void>> updateEvent(SalesEvent event) =>
      _localDataSource.updateEvent(SalesEventDto.fromEntity(event));

  @override
  Future<Result<void>> deleteEvent(int eventId) => _localDataSource.deleteEvent(eventId);

  @override
  Future<Result<void>> addExpense(EventExpense expense) =>
      _localDataSource.addExpense(EventExpenseDto.fromEntity(expense));

  @override
  Future<Result<void>> updateExpense(EventExpense expense) =>
      _localDataSource.updateExpense(EventExpenseDto.fromEntity(expense));

  @override
  Future<Result<void>> deleteExpense(int expenseId) => _localDataSource.deleteExpense(expenseId);

  @override
  Future<Result<List<Sale>>> getSales({int? eventId}) async {
    final result = await _localDataSource.getSales(eventId: eventId);
    return switch (result) {
      Success(:final data) => Success(data.map((s) => s.toEntity()).toList()),
      Failure(:final message) => Failure(message),
    };
  }

  @override
  Future<Result<int>> registerSale({
    int? eventId,
    int? customerId,
    String? customerName,
    required double totalAmount,
    double discountAmount = 0.0,
    String? discountSummary,
    double extraProfit = 0.0,
    double? initialPaidAmount,
    double initialFeeAmount = 0.0,
    required String paymentMethod,
    required String status,
    String? notes,
    required List<CartItem> items,
    List<({int productId, String productName, int giftQty, int? sourceProductId, int unitsRedeemed, String? rewardNote})> loyaltyGifts = const [],
  }) =>
      _localDataSource.registerSale(
        eventId: eventId,
        customerId: customerId,
        customerName: customerName,
        totalAmount: totalAmount,
        discountAmount: discountAmount,
        discountSummary: discountSummary,
        extraProfit: extraProfit,
        initialPaidAmount: initialPaidAmount,
        initialFeeAmount: initialFeeAmount,
        paymentMethod: paymentMethod,
        status: status,
        notes: notes,
        items: items,
        loyaltyGifts: loyaltyGifts,
      );

  @override
  Future<Result<void>> addSalePayment({
    required int saleId,
    required double amount,
    required String paymentMethod,
    double feeAmount = 0.0,
    String? note,
    bool markDelivered = false,
  }) =>
      _localDataSource.addSalePayment(
        saleId: saleId,
        amount: amount,
        paymentMethod: paymentMethod,
        feeAmount: feeAmount,
        note: note,
        markDelivered: markDelivered,
      );

  @override
  Future<Result<void>> updateFullSale({
    required int saleId,
    required String customerName,
    required String status,
    required String paymentMethod,
    String? notes,
    required double totalAmount,
    required double discountAmount,
    String? discountSummary,
    double extraProfit = 0.0,
    required List<CartItem> items,
  }) =>
      _localDataSource.updateFullSale(
        saleId: saleId,
        customerName: customerName,
        status: status,
        paymentMethod: paymentMethod,
        notes: notes,
        totalAmount: totalAmount,
        discountAmount: discountAmount,
        discountSummary: discountSummary,
        extraProfit: extraProfit,
        items: items,
      );

  @override
  Future<Result<void>> updateSaleStatus(int saleId, String status, {String? paymentMethod}) =>
      _localDataSource.updateSaleStatus(saleId, status, paymentMethod: paymentMethod);

  @override
  Future<Result<void>> updateSaleDetails({required int saleId, required String customerName, required String paymentMethod, String? notes}) =>
      _localDataSource.updateSaleDetails(saleId: saleId, customerName: customerName, paymentMethod: paymentMethod, notes: notes);

  @override
  Future<Result<void>> deleteSale(int saleId) => _localDataSource.deleteSale(saleId);
}
