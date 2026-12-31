import '../../../../core/result/result.dart';
import '../entities/cart_item.dart';
import '../entities/sale.dart';
import '../entities/sales_event.dart';
import '../repositories/i_sale_repository.dart';

class GetEventsUseCase {
  final ISaleRepository _repository;
  const GetEventsUseCase(this._repository);
  Future<Result<List<SalesEvent>>> call() => _repository.getEvents();
}

class CreateEventUseCase {
  final ISaleRepository _repository;
  const CreateEventUseCase(this._repository);
  Future<Result<int>> call(SalesEvent event) => _repository.createEvent(event);
}

class UpdateEventUseCase {
  final ISaleRepository _repository;
  const UpdateEventUseCase(this._repository);
  Future<Result<void>> call(SalesEvent event) => _repository.updateEvent(event);
}

class DeleteEventUseCase {
  final ISaleRepository _repository;
  const DeleteEventUseCase(this._repository);
  Future<Result<void>> call(int eventId) => _repository.deleteEvent(eventId);
}

class AddExpenseUseCase {
  final ISaleRepository _repository;
  const AddExpenseUseCase(this._repository);
  Future<Result<void>> call(EventExpense expense) => _repository.addExpense(expense);
}

class UpdateExpenseUseCase {
  final ISaleRepository _repository;
  const UpdateExpenseUseCase(this._repository);
  Future<Result<void>> call(EventExpense expense) => _repository.updateExpense(expense);
}

class DeleteExpenseUseCase {
  final ISaleRepository _repository;
  const DeleteExpenseUseCase(this._repository);
  Future<Result<void>> call(int expenseId) => _repository.deleteExpense(expenseId);
}

class GetSalesUseCase {
  final ISaleRepository _repository;
  const GetSalesUseCase(this._repository);
  Future<Result<List<Sale>>> call({int? eventId}) => _repository.getSales(eventId: eventId);
}

class RegisterSaleUseCase {
  final ISaleRepository _repository;
  const RegisterSaleUseCase(this._repository);

  Future<Result<int>> call({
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
      _repository.registerSale(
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
}

class AddSalePaymentUseCase {
  final ISaleRepository _repository;
  const AddSalePaymentUseCase(this._repository);
  Future<Result<void>> call({
    required int saleId,
    required double amount,
    required String paymentMethod,
    double feeAmount = 0.0,
    String? note,
    bool markDelivered = false,
  }) =>
      _repository.addSalePayment(
        saleId: saleId,
        amount: amount,
        paymentMethod: paymentMethod,
        feeAmount: feeAmount,
        note: note,
        markDelivered: markDelivered,
      );
}

class UpdateFullSaleUseCase {
  final ISaleRepository _repository;
  const UpdateFullSaleUseCase(this._repository);
  Future<Result<void>> call({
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
      _repository.updateFullSale(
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
}

class UpdateSaleStatusUseCase {
  final ISaleRepository _repository;
  const UpdateSaleStatusUseCase(this._repository);
  Future<Result<void>> call(int saleId, String status, {String? paymentMethod}) =>
      _repository.updateSaleStatus(saleId, status, paymentMethod: paymentMethod);
}

class UpdateSaleDetailsUseCase {
  final ISaleRepository _repository;
  const UpdateSaleDetailsUseCase(this._repository);
  Future<Result<void>> call({required int saleId, required String customerName, required String paymentMethod, String? notes}) =>
      _repository.updateSaleDetails(saleId: saleId, customerName: customerName, paymentMethod: paymentMethod, notes: notes);
}

class DeleteSaleUseCase {
  final ISaleRepository _repository;
  const DeleteSaleUseCase(this._repository);
  Future<Result<void>> call(int saleId) => _repository.deleteSale(saleId);
}
