import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import '../../../../core/result/result.dart';
import '../../../products/domain/entities/combo.dart';
import '../../../products/domain/entities/product.dart';
import '../../../settings/domain/entities/app_settings.dart';
import '../../domain/entities/cart_item.dart';
import '../../domain/entities/sale.dart';
import '../../domain/entities/sales_event.dart';
import '../../domain/entities/sales_insights.dart';
import 'sale_di.dart';

part 'sale_riverpod.freezed.dart';

typedef AppliedCombo = ({
  String name,
  int count,
  double totalPrice,
  double savings,
});
typedef AppliedBundle = ({String productName, int count, double savings});

// Detecta combos completos en el carrito priorizando mayor ahorro y calcula descuentos por cantidad al sobrante
({
  List<AppliedCombo> appliedCombos,
  List<AppliedBundle> appliedBundles,
  double finalSubtotal,
  double comboSavings,
  double bundleSavings,
})
evaluateCartCombos(Map<int, CartItem> cartItems, List<Combo> combos) {
  final remaining = <int, int>{
    for (final e in cartItems.entries) e.key: e.value.quantity,
  };
  final candidates = <({Combo combo, double unitSavings})>[];

  for (final combo in combos) {
    if (!combo.isActive || combo.items.isEmpty) continue;
    var allPresent = true;
    var regularPrice = 0.0;
    for (final ci in combo.items) {
      final cartItem = cartItems[ci.productId];
      if (cartItem == null || ci.quantity <= 0) {
        allPresent = false;
        break;
      }
      regularPrice += cartItem.unitPrice * ci.quantity;
    }
    if (!allPresent) continue;
    final unitSavings = regularPrice - combo.salePrice;
    if (unitSavings > 0)
      candidates.add((combo: combo, unitSavings: unitSavings));
  }

  // Prioriza combos con más productos distintos, luego más piezas totales y al final mayor descuento
  candidates.sort((a, b) {
    final distinctCmp = b.combo.items.length.compareTo(a.combo.items.length);
    if (distinctCmp != 0) return distinctCmp;
    final unitsA = a.combo.items.fold<int>(0, (sum, i) => sum + i.quantity);
    final unitsB = b.combo.items.fold<int>(0, (sum, i) => sum + i.quantity);
    final unitsCmp = unitsB.compareTo(unitsA);
    if (unitsCmp != 0) return unitsCmp;
    return b.unitSavings.compareTo(a.unitSavings);
  });

  final applied = <AppliedCombo>[];
  var comboTotal = 0.0;
  var totalSavings = 0.0;

  for (final entry in candidates) {
    var count = 1 << 30;
    for (final ci in entry.combo.items) {
      final avail = remaining[ci.productId] ?? 0;
      final possible = avail ~/ ci.quantity;
      if (possible < count) count = possible;
    }
    if (count <= 0 || count == (1 << 30)) continue;
    for (final ci in entry.combo.items) {
      remaining[ci.productId] =
          (remaining[ci.productId] ?? 0) - (ci.quantity * count);
    }
    final price = entry.combo.salePrice * count;
    final saved = entry.unitSavings * count;
    comboTotal += price;
    totalSavings += saved;
    applied.add((
      name: entry.combo.name,
      count: count,
      totalPrice: price,
      savings: saved,
    ));
  }

  final appliedBundles = <AppliedBundle>[];
  var remainderTotal = 0.0;
  var bundleSavings = 0.0;
  for (final e in cartItems.entries) {
    final left = remaining[e.key] ?? 0;
    if (left <= 0) continue;
    final adjusted = e.value.copyWith(quantity: left);
    final regular = adjusted.unitPrice * left;
    final actual = adjusted.subtotal;
    remainderTotal += actual;
    if (regular > actual + 0.001 && adjusted.hasBundle) {
      final saved = regular - actual;
      bundleSavings += saved;
      appliedBundles.add((
        productName: adjusted.productName,
        count: left ~/ adjusted.bundleQuantity!,
        savings: saved,
      ));
    }
  }

  return (
    appliedCombos: applied,
    appliedBundles: appliedBundles,
    finalSubtotal: comboTotal + remainderTotal,
    comboSavings: totalSavings,
    bundleSavings: bundleSavings,
  );
}

String? buildDiscountSummary({
  required List<AppliedCombo> appliedCombos,
  required List<AppliedBundle> appliedBundles,
  required double eventDiscountPercent,
  required double eventDiscountAmount,
}) {
  final lines = <String>[];
  for (final c in appliedCombos) {
    final prefix = c.count > 1 ? '${c.count}× ' : '';
    lines.add('${prefix}Combo ${c.name}|${c.savings.toStringAsFixed(2)}');
  }
  for (final b in appliedBundles) {
    final prefix = b.count > 1 ? '${b.count}× ' : '';
    lines.add(
      '${prefix}Paquete ${b.productName}|${b.savings.toStringAsFixed(2)}',
    );
  }
  if (eventDiscountAmount > 0 && eventDiscountPercent > 0) {
    final pct = eventDiscountPercent.toStringAsFixed(
      eventDiscountPercent % 1 == 0 ? 0 : 1,
    );
    lines.add(
      'Descuento evento -$pct%|${eventDiscountAmount.toStringAsFixed(2)}',
    );
  }
  return lines.isEmpty ? null : lines.join('\n');
}

@freezed
abstract class SaleState with _$SaleState {
  const SaleState._();

  const factory SaleState({
    @Default({}) Map<int, CartItem> cartItems,
    @Default([]) List<Combo> activeCombos,
    @Default([]) List<Sale> salesHistory,
    @Default([]) List<SalesEvent> events,
    SalesEvent? selectedEvent,
    @Default(false) bool isLoading,
    String? errorMessage,
  }) = _SaleState;

  int get totalItemCount =>
      cartItems.values.fold(0, (sum, item) => sum + item.quantity);
  bool get cartHasOutOfStock =>
      cartItems.values.any((item) => item.quantity > item.maxStock);
  ({
    List<AppliedCombo> appliedCombos,
    List<AppliedBundle> appliedBundles,
    double finalSubtotal,
    double comboSavings,
    double bundleSavings,
  })
  get _evaluation => evaluateCartCombos(cartItems, activeCombos);
  List<AppliedCombo> get appliedCombos => _evaluation.appliedCombos;
  List<AppliedBundle> get appliedBundles => _evaluation.appliedBundles;
  double get comboSavings => _evaluation.comboSavings;
  double get bundleSavings => _evaluation.bundleSavings;
  double get subtotalAmount => _evaluation.finalSubtotal;
  double get eventDiscountPercent => selectedEvent?.discountPercent ?? 0.0;
  double get discountAmount => eventDiscountPercent > 0
      ? subtotalAmount * (eventDiscountPercent / 100.0)
      : 0.0;
  double get totalDiscountAmount =>
      comboSavings + bundleSavings + discountAmount;
  String? get discountSummary => buildDiscountSummary(
    appliedCombos: appliedCombos,
    appliedBundles: appliedBundles,
    eventDiscountPercent: eventDiscountPercent,
    eventDiscountAmount: discountAmount,
  );
  double get totalAmount =>
      (subtotalAmount - discountAmount).clamp(0.0, double.infinity);
  double get totalCash => _sumByMethod('efectivo');
  double get totalCard => _sumByMethod('tarjeta');
  double get totalCardFees => salesHistory.fold(
    0.0,
    (sum, s) => sum + s.payments.fold(0.0, (ps, p) => ps + p.feeAmount),
  );
  double get totalTransfer => _sumByMethod('transferencia');
  double get totalGrossSales =>
      salesHistory.fold(0.0, (sum, s) => sum + s.totalAmount);
  double get totalExtraProfit =>
      salesHistory.fold(0.0, (sum, s) => sum + s.extraProfit);
  // Ganancia extra ya cobrada agrupada por método para cuadrar la sumatoria sin contar pendientes
  ({double cash, double card, double transfer}) get extraProfitByMethod {
    var cash = 0.0, card = 0.0, transfer = 0.0;
    for (final s in salesHistory) {
      if (s.extraProfit <= 0 || s.totalPaid <= 0.009) continue;
      final collectedExtra = s.extraProfit <= s.totalPaid ? s.extraProfit : s.totalPaid;
      final method = (s.payments.isNotEmpty ? s.payments.first.paymentMethod : s.paymentMethod).toLowerCase();
      if (method.contains('tarjeta')) {
        card += collectedExtra;
      } else if (method.contains('transfer')) {
        transfer += collectedExtra;
      } else if (method.contains('efectivo')) {
        cash += collectedExtra;
      }
    }
    return (cash: cash, card: card, transfer: transfer);
  }
  double get totalProductCost =>
      salesHistory.fold(0.0, (sum, s) => sum + s.costOfGoodsSold);
  double get totalManualExpenses => selectedEvent?.totalExpenses ?? 0.0;
  double get totalCollected => totalCash + totalCard + totalTransfer;
  double get totalExpenses => totalProductCost + totalManualExpenses;
  double get netProfit => totalCollected - totalExpenses - totalCardFees;
  List<({String productName, int quantity, double totalCost})>
  get soldProductCosts {
    final byProduct = <String, ({int qty, double cost})>{};
    for (final sale in salesHistory) {
      for (final item in sale.items) {
        final prev = byProduct[item.productName] ?? (qty: 0, cost: 0.0);
        byProduct[item.productName] = (
          qty: prev.qty + item.quantity,
          cost: prev.cost + (item.quantity * item.unitCost),
        );
      }
    }
    return byProduct.entries
        .where((e) => e.value.cost > 0)
        .map(
          (e) => (
            productName: e.key,
            quantity: e.value.qty,
            totalCost: e.value.cost,
          ),
        )
        .toList()
      ..sort((a, b) => b.totalCost.compareTo(a.totalCost));
  }

  bool get isEventFinalized =>
      selectedEvent != null && !selectedEvent!.isActive;
  int get pendingApartadosCount =>
      salesHistory.where((s) => s.isPendingPayment).length;
  double get totalPendingApartados => salesHistory
      .where((s) => s.isPendingPayment)
      .fold(0.0, (sum, s) => sum + s.pendingBalance);

  double _sumByMethod(String method) => salesHistory.fold(0.0, (sum, s) {
    if (s.payments.isNotEmpty) {
      return sum +
          s.payments
              .where((p) => p.paymentMethod.toLowerCase() == method)
              .fold(0.0, (ps, p) => ps + p.amount);
    }
    return s.paymentMethod.toLowerCase() == method ? sum + s.totalAmount : sum;
  });
}

class SaleNotifier extends Notifier<SaleState> {
  @override
  SaleState build() => const SaleState();

  void setActiveCombos(List<Combo> combos) =>
      state = state.copyWith(activeCombos: combos);

  // Agrega todos los productos de un combo al carrito permitiendo pedidos si falta stock
  bool addComboToCart(Combo combo, Map<int, Product> productsById) {
    if (!combo.isCompleteIn(productsById)) return false;
    final next = Map<int, CartItem>.from(state.cartItems);
    for (final ci in combo.items) {
      final product = productsById[ci.productId]!;
      final current = next[ci.productId];
      next[ci.productId] = current != null
          ? current.copyWith(
              quantity: current.quantity + ci.quantity,
              maxStock: product.stock,
              bundleQuantity: product.bundleQuantity,
              bundlePrice: product.bundlePrice,
            )
          : CartItem(
              productId: product.id!,
              productName: product.name,
              unitPrice: product.salePrice,
              maxStock: product.stock,
              quantity: ci.quantity,
              bundleQuantity: product.bundleQuantity,
              bundlePrice: product.bundlePrice,
            );
    }
    state = state.copyWith(cartItems: next);
    return true;
  }

  void removeComboFromCart(Combo combo) {
    final next = Map<int, CartItem>.from(state.cartItems);
    for (final ci in combo.items) {
      final current = next[ci.productId];
      if (current == null) continue;
      final remaining = current.quantity - ci.quantity;
      if (remaining > 0) {
        next[ci.productId] = current.copyWith(quantity: remaining);
      } else {
        next.remove(ci.productId);
      }
    }
    state = state.copyWith(cartItems: next);
  }

  void setSelectedEvent(SalesEvent? event) {
    state = state.copyWith(selectedEvent: event);
    loadSalesHistory();
  }

  void addToCart({
    required int productId,
    required String productName,
    required double unitPrice,
    required int maxStock,
    int? bundleQuantity,
    double? bundlePrice,
  }) {
    final current = state.cartItems[productId];
    if (current != null) {
      state = state.copyWith(
        cartItems: {
          ...state.cartItems,
          productId: current.copyWith(
            quantity: current.quantity + 1,
            maxStock: maxStock,
            bundleQuantity: bundleQuantity,
            bundlePrice: bundlePrice,
          ),
        },
      );
      return;
    }
    state = state.copyWith(
      cartItems: {
        ...state.cartItems,
        productId: CartItem(
          productId: productId,
          productName: productName,
          unitPrice: unitPrice,
          maxStock: maxStock,
          bundleQuantity: bundleQuantity,
          bundlePrice: bundlePrice,
        ),
      },
    );
  }

  void decreaseQuantity(int productId) {
    final current = state.cartItems[productId];
    if (current == null) return;
    final next = Map<int, CartItem>.from(state.cartItems);
    if (current.quantity > 1) {
      next[productId] = current.copyWith(quantity: current.quantity - 1);
    } else {
      next.remove(productId);
    }
    state = state.copyWith(cartItems: next);
  }

  void clearCart() => state = state.copyWith(cartItems: {});

  Future<void> loadEvents() async {
    final result = await ref.read(getEventsUseCaseProvider)();
    switch (result) {
      case Success(:final data):
        SalesEvent? selected = state.selectedEvent;
        if (data.isNotEmpty && selected == null) {
          selected = data.first;
        } else if (selected != null) {
          final match = data.where((e) => e.id != null && e.id == selected!.id);
          selected = match.isNotEmpty
              ? match.first
              : (data.isNotEmpty ? data.first : null);
        }
        state = state.copyWith(
          events: data,
          selectedEvent: selected,
          errorMessage: null,
        );
      case Failure(:final message):
        state = state.copyWith(errorMessage: message);
    }
  }

  Future<bool> createEvent({
    required String name,
    String? description,
    DateTime? date,
    bool isActive = true,
    double discountPercent = 0.0,
  }) async {
    final event = SalesEvent(
      name: name,
      description: description,
      createdAt: date ?? DateTime.now(),
      isActive: isActive,
      discountPercent: discountPercent,
    );
    final result = await ref.read(createEventUseCaseProvider)(event);
    switch (result) {
      case Success(:final data):
        await loadEvents();
        final created = state.events.where((e) => e.id == data);
        if (created.isNotEmpty) {
          state = state.copyWith(selectedEvent: created.first);
        }
        await loadSalesHistory();
        return true;
      case Failure(:final message):
        return _setError(message);
    }
  }

  Future<bool> updateEvent({
    required int id,
    required String name,
    String? description,
    required DateTime date,
    bool isActive = true,
    double discountPercent = 0.0,
    double? cashCounted,
    bool clearCashCounted = false,
  }) async {
    final existing =
        state.events.where((e) => e.id == id).firstOrNull ??
        state.selectedEvent;
    final updated = SalesEvent(
      id: id,
      name: name,
      description: description,
      createdAt: date,
      isActive: isActive,
      discountPercent: discountPercent,
      cashCounted: clearCashCounted
          ? null
          : (cashCounted ?? existing?.cashCounted),
      expenses: existing?.expenses ?? const [],
    );
    final result = await ref.read(updateEventUseCaseProvider)(updated);
    return switch (result) {
      Success() => await _reloadEvents(selectId: id),
      Failure(:final message) => _setError(message),
    };
  }

  Future<bool> deleteEvent(int eventId) async {
    final result = await ref.read(deleteEventUseCaseProvider)(eventId);
    switch (result) {
      case Success():
        state = state.copyWith(selectedEvent: null);
        await loadEvents();
        await loadSalesHistory();
        return true;
      case Failure(:final message):
        return _setError(message);
    }
  }

  Future<bool> addExpense(String description, double amount) async {
    final eventId = state.selectedEvent?.id;
    if (eventId == null) return false;
    final expense = EventExpense(
      eventId: eventId,
      description: description,
      amount: amount,
      dateTime: DateTime.now(),
    );
    final result = await ref.read(addExpenseUseCaseProvider)(expense);
    return switch (result) {
      Success() => await _reloadEvents(),
      Failure(:final message) => _setError(message),
    };
  }

  Future<bool> updateExpense(EventExpense expense) async {
    final result = await ref.read(updateExpenseUseCaseProvider)(expense);
    return switch (result) {
      Success() => await _reloadEvents(),
      Failure(:final message) => _setError(message),
    };
  }

  Future<bool> deleteExpense(int expenseId) async {
    final result = await ref.read(deleteExpenseUseCaseProvider)(expenseId);
    return switch (result) {
      Success() => await _reloadEvents(),
      Failure(:final message) => _setError(message),
    };
  }

  Future<void> loadSalesHistory() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    final result = await ref.read(getSalesUseCaseProvider)(
      eventId: state.selectedEvent?.id,
    );
    state = switch (result) {
      Success(:final data) => state.copyWith(
        salesHistory: data,
        isLoading: false,
      ),
      Failure(:final message) => state.copyWith(
        isLoading: false,
        errorMessage: message,
      ),
    };
  }

  Future<Sale?> completeSale({
    int? customerId,
    required String customerName,
    required String paymentMethod,
    String status = 'Entregado',
    double extraProfit = 0.0,
    double? initialPaidAmount,
    double initialFeeAmount = 0.0,
    String? notes,
    List<({int productId, String productName, int giftQty, int? sourceProductId, int unitsRedeemed, String? rewardNote})> loyaltyGifts = const [],
  }) async {
    if (state.cartItems.isEmpty) return null;
    final safeExtra = extraProfit > 0 ? extraProfit : 0.0;
    final result = await ref.read(registerSaleUseCaseProvider)(
      eventId: state.selectedEvent?.id,
      customerId: customerId,
      customerName: customerName,
      totalAmount: state.totalAmount + safeExtra,
      discountAmount: state.totalDiscountAmount,
      discountSummary: state.discountSummary,
      extraProfit: safeExtra,
      initialPaidAmount: initialPaidAmount,
      initialFeeAmount: initialFeeAmount,
      paymentMethod: paymentMethod,
      status: status,
      notes: notes,
      items: state.cartItems.values.toList(),
      loyaltyGifts: loyaltyGifts,
    );
    switch (result) {
      case Success(:final data):
        clearCart();
        await loadSalesHistory();
        final matches = state.salesHistory.where((s) => s.id == data);
        return matches.isNotEmpty ? matches.first : null;
      case Failure(:final message):
        _setError(message);
        return null;
    }
  }

  // Registra un ticket de cortesía por $0.00 descontando stock del regalo y sellos del origen
  Future<bool> redeemLoyaltyGiftTicket({
    required int customerId,
    required String customerName,
    required int sourceProductId,
    required int giftProductId,
    required String giftProductName,
    int giftQty = 1,
    required int unitsRedeemed,
    String? rewardNote,
  }) async {
    final result = await ref.read(registerSaleUseCaseProvider)(
      eventId: state.selectedEvent?.id,
      customerId: customerId,
      customerName: customerName,
      totalAmount: 0.0,
      discountAmount: 0.0,
      paymentMethod: 'Cortesía',
      status: 'Entregado',
      notes: rewardNote?.isNotEmpty == true ? 'Regalo de lealtad: $rewardNote' : 'Regalo de lealtad',
      items: const [],
      loyaltyGifts: [
        (
          productId: giftProductId,
          productName: giftProductName,
          giftQty: giftQty,
          sourceProductId: sourceProductId,
          unitsRedeemed: unitsRedeemed,
          rewardNote: rewardNote,
        ),
      ],
    );
    switch (result) {
      case Success():
        await loadSalesHistory();
        return true;
      case Failure(:final message):
        return _setError(message);
    }
  }

  Future<bool> addSalePayment({
    required int saleId,
    required double amount,
    required String paymentMethod,
    double feeAmount = 0.0,
    String? note,
    bool markDelivered = false,
  }) async {
    final result = await ref.read(addSalePaymentUseCaseProvider)(
      saleId: saleId,
      amount: amount,
      paymentMethod: paymentMethod,
      feeAmount: feeAmount,
      note: note,
      markDelivered: markDelivered,
    );
    switch (result) {
      case Success():
        await loadSalesHistory();
        return true;
      case Failure(:final message):
        return _setError(message);
    }
  }

  Future<bool> updateFullSale({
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
  }) async {
    final result = await ref.read(updateFullSaleUseCaseProvider)(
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
    switch (result) {
      case Success():
        await loadSalesHistory();
        return true;
      case Failure(:final message):
        return _setError(message);
    }
  }

  Future<bool> updateSaleStatus(
    int saleId,
    String newStatus, {
    String? paymentMethod,
  }) async {
    final result = await ref.read(updateSaleStatusUseCaseProvider)(
      saleId,
      newStatus,
      paymentMethod: paymentMethod,
    );
    switch (result) {
      case Success():
        await loadSalesHistory();
        return true;
      case Failure(:final message):
        return _setError(message);
    }
  }

  Future<bool> updateSaleDetails({
    required int saleId,
    required String customerName,
    required String paymentMethod,
    String? notes,
  }) async {
    final result = await ref.read(updateSaleDetailsUseCaseProvider)(
      saleId: saleId,
      customerName: customerName,
      paymentMethod: paymentMethod,
      notes: notes,
    );
    switch (result) {
      case Success():
        await loadSalesHistory();
        return true;
      case Failure(:final message):
        return _setError(message);
    }
  }

  Future<bool> deleteSale(int saleId) async {
    final result = await ref.read(deleteSaleUseCaseProvider)(saleId);
    switch (result) {
      case Success():
        await loadSalesHistory();
        return true;
      case Failure(:final message):
        return _setError(message);
    }
  }

  Future<bool> _reloadEvents({int? selectId}) async {
    await loadEvents();
    if (selectId != null) {
      final found = state.events.where((e) => e.id == selectId);
      if (found.isNotEmpty) state = state.copyWith(selectedEvent: found.first);
    }
    return true;
  }

  bool _setError(String message) {
    state = state.copyWith(errorMessage: message);
    return false;
  }
}

final saleProvider = NotifierProvider<SaleNotifier, SaleState>(
  SaleNotifier.new,
);

// Ventas con saldo pendiente según el plazo fijo de apartados vencidos
final overduePendingSalesProvider = FutureProvider<List<Sale>>((ref) async {
  ref.watch(saleProvider.select((s) => s.salesHistory));
  ref.watch(saleProvider.select((s) => s.events));
  final result = await ref.read(getSalesUseCaseProvider)(eventId: null);
  return switch (result) {
    Success(:final data) => filterOverduePendingSales(data, minDays: AppSettings.overdueApartadoDays),
    Failure() => const [],
  };
});
