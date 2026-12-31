import '../../../../core/result/result.dart';
import '../entities/cart_item.dart';
import '../entities/sale.dart';
import '../entities/sales_event.dart';

abstract class ISaleRepository {
  Future<Result<List<SalesEvent>>> getEvents();
  Future<Result<int>> createEvent(SalesEvent event);
  Future<Result<void>> updateEvent(SalesEvent event);
  Future<Result<void>> deleteEvent(int eventId);
  Future<Result<void>> addExpense(EventExpense expense);
  Future<Result<void>> updateExpense(EventExpense expense);
  Future<Result<void>> deleteExpense(int expenseId);
  Future<Result<List<Sale>>> getSales({int? eventId});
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
  });
  Future<Result<void>> addSalePayment({
    required int saleId,
    required double amount,
    required String paymentMethod,
    double feeAmount = 0.0,
    String? note,
    bool markDelivered = false,
  });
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
  });
  Future<Result<void>> updateSaleStatus(int saleId, String status, {String? paymentMethod});
  Future<Result<void>> updateSaleDetails({required int saleId, required String customerName, required String paymentMethod, String? notes});
  Future<Result<void>> deleteSale(int saleId);
}
