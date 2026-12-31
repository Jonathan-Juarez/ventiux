import 'package:flutter_test/flutter_test.dart';
import 'package:ventiux/core/utils/app_validators.dart';
import 'package:ventiux/features/products/data/models/product_dto.dart';
import 'package:ventiux/features/products/domain/entities/combo.dart';
import 'package:ventiux/features/products/domain/entities/product.dart';
import 'package:ventiux/features/sales/domain/entities/cart_item.dart';
import 'package:ventiux/features/sales/data/models/sale_dto.dart';
import 'package:ventiux/features/sales/domain/entities/sale.dart';
import 'package:ventiux/features/sales/domain/entities/sales_event.dart';
import 'package:ventiux/features/sales/domain/entities/sales_insights.dart';
import 'package:ventiux/features/sales/presentation/providers/sale_riverpod.dart';
import 'package:ventiux/features/customers/data/sources/customer_local_datasource.dart';
import 'package:ventiux/features/settings/domain/entities/app_settings.dart';

void main() {
  test('ProductDto maps sqlite values to Product entity and back', () {
    final dto = ProductDto.fromMap({
      'id': 7,
      'name': 'Taco de canasta',
      'description': 'Orden de 3',
      'category': 'Comidas Preparadas',
      'cost_price': 10,
      'sale_price': 25.5,
      'stock': 4,
      'min_stock': 5,
      'unit': 'orden',
      'barcode': 'TC-01',
      'is_active': 1,
    });
    final entity = dto.toEntity();
    expect(entity.isLowStock, isTrue);
    expect(entity.salePrice, 25.5);
    expect(ProductDto.fromEntity(entity).toMap()['is_active'], 1);
  });

  test(
    'SaleState calculates gross, expenses, net profit and payment totals',
    () {
      final now = DateTime(2026, 12, 20);
      final state = SaleState(
        selectedEvent: SalesEvent(
          id: 1,
          name: 'Venta 1',
          createdAt: now,
          expenses: [
            EventExpense(
              id: 1,
              eventId: 1,
              description: 'Harina',
              amount: 120,
              dateTime: now,
            ),
          ],
        ),
        salesHistory: [
          Sale(
            id: 1,
            dateTime: now,
            totalAmount: 200,
            paymentMethod: 'Efectivo',
          ),
          Sale(
            id: 2,
            dateTime: now,
            totalAmount: 150,
            paymentMethod: 'Tarjeta',
          ),
          Sale(
            id: 3,
            dateTime: now,
            totalAmount: 50,
            paymentMethod: 'Transferencia',
          ),
          Sale(
            id: 4,
            dateTime: now,
            totalAmount: 80,
            paymentMethod: 'Pendiente',
            status: 'Apartado',
          ),
        ],
        cartItems: const {
          1: CartItem(
            productId: 1,
            productName: 'Pan',
            unitPrice: 15,
            maxStock: 10,
            quantity: 3,
          ),
        },
      );
      expect(state.totalGrossSales, 480);
      expect(state.totalCollected, 400);
      expect(state.totalExpenses, 120);
      expect(state.netProfit, 280);
      expect(state.totalCash, 200);
      expect(state.totalCard, 150);
      expect(state.totalTransfer, 50);
      expect(state.pendingApartadosCount, 1);
      expect(state.totalPendingApartados, 80);
      expect(state.totalAmount, 45);
      expect(state.totalItemCount, 3);
    },
  );

  test('Product entity equality uses Equatable props', () {
    const a = Product(
      id: 1,
      name: 'Agua',
      category: 'Bebidas',
      salePrice: 12,
      stock: 5,
    );
    const b = Product(
      id: 1,
      name: 'Agua',
      category: 'Bebidas',
      salePrice: 12,
      stock: 5,
    );
    expect(a, equals(b));
  });

  test('AppValidators.clabeOrCard accepts empty, 16 or 18 digits only', () {
    expect(AppValidators.clabeOrCard(''), isNull);
    expect(AppValidators.clabeOrCard('1234567812345678'), isNull);
    expect(AppValidators.clabeOrCard('012345678901234567'), isNull);
    expect(AppValidators.clabeOrCard('12345'), isNotNull);
    expect(AppValidators.clabeOrCard('123456781234abcd'), isNotNull);
  });

  test('SaleState sums automatic product cost plus manual expenses', () {
    final now = DateTime(2026, 12, 21);
    final itemDto = SaleItemDto.fromMap({
      'id': 1,
      'sale_id': 1,
      'product_id': 2,
      'product_name': 'Tamal',
      'quantity': 4,
      'unit_price': 25,
      'unit_cost': 10.5,
      'subtotal': 100,
    });
    final state = SaleState(
      selectedEvent: SalesEvent(
        id: 1,
        name: 'Feria',
        createdAt: now,
        expenses: [
          EventExpense(
            id: 1,
            eventId: 1,
            description: 'Gasolina',
            amount: 80,
            dateTime: now,
          ),
        ],
      ),
      salesHistory: [
        Sale(
          id: 1,
          dateTime: now,
          totalAmount: 100,
          items: [itemDto.toEntity()],
        ),
      ],
    );
    expect(state.totalProductCost, 42);
    expect(state.totalManualExpenses, 80);
    expect(state.totalExpenses, 122);
    expect(state.netProfit, -22);
    expect(state.soldProductCosts, [
      (productName: 'Tamal', quantity: 4, totalCost: 42.0),
    ]);
  });

  test(
    'CartItem applies bundle pricing and SaleState applies event discount',
    () {
      final now = DateTime(2026, 12, 21);
      const item = CartItem(
        productId: 1,
        productName: 'Empanada',
        unitPrice: 20,
        maxStock: 10,
        quantity: 4,
        bundleQuantity: 3,
        bundlePrice: 50,
      );
      expect(item.subtotal, 70);
      final state = SaleState(
        selectedEvent: SalesEvent(
          id: 1,
          name: 'Promo',
          createdAt: now,
          discountPercent: 10,
        ),
        cartItems: const {1: item},
      );
      expect(state.subtotalAmount, 70);
      expect(state.discountAmount, 7);
      expect(state.totalAmount, 63);
    },
  );

  test('SaleState excludes paid apartados from pending balance', () {
    final now = DateTime(2026, 12, 21);
    final paidApartado = Sale(
      id: 1,
      dateTime: now,
      totalAmount: 90,
      paymentMethod: 'Efectivo',
      status: 'Apartado',
    );
    final unpaidApartado = Sale(
      id: 2,
      dateTime: now,
      totalAmount: 60,
      paymentMethod: 'Pendiente',
      status: 'Apartado',
    );
    expect(paidApartado.isPaidApartado, isTrue);
    expect(paidApartado.isPendingPayment, isFalse);
    expect(unpaidApartado.isPendingPayment, isTrue);
    final state = SaleState(salesHistory: [paidApartado, unpaidApartado]);
    expect(state.pendingApartadosCount, 1);
    expect(state.totalPendingApartados, 60);
    expect(state.totalCash, 90);
  });

  test(
    'SaleState automatically detects combos and applies bundle pricing only to leftovers',
    () {
      const combo = Combo(
        id: 1,
        name: 'Desayuno',
        salePrice: 45,
        items: [
          ComboItem(productId: 1, quantity: 1),
          ComboItem(productId: 2, quantity: 1),
        ],
      );
      const cafe = CartItem(
        productId: 1,
        productName: 'Café',
        unitPrice: 30,
        maxStock: 10,
        quantity: 2,
      );
      const pan = CartItem(
        productId: 2,
        productName: 'Pan',
        unitPrice: 25,
        maxStock: 10,
        quantity: 1,
      );

      // 2 cafés + 1 pan => 1 combo ($45, ahorra $10) + 1 café suelto ($30) = $75
      final state = SaleState(
        activeCombos: const [combo],
        cartItems: const {1: cafe, 2: pan},
      );
      expect(state.appliedCombos.length, 1);
      expect(state.comboSavings, 10);
      expect(state.totalAmount, 75);

      // Solo café sin pan => no aplica combo
      final onlyCafe = SaleState(
        activeCombos: const [combo],
        cartItems: const {1: cafe},
      );
      expect(onlyCafe.appliedCombos, isEmpty);
      expect(onlyCafe.comboSavings, 0);
      expect(onlyCafe.totalAmount, 60);
    },
  );

  test(
    'SaleState computes mixed partial payments and real pending balance',
    () {
      final now = DateTime(2026, 12, 21);
      final partialSale = Sale(
        id: 1,
        dateTime: now,
        totalAmount: 150,
        paymentMethod: 'Transferencia',
        status: 'Entregado',
        payments: [
          SalePayment(
            id: 1,
            saleId: 1,
            amount: 50,
            paymentMethod: 'Efectivo',
            dateTime: now,
          ),
          SalePayment(
            id: 2,
            saleId: 1,
            amount: 40,
            paymentMethod: 'Transferencia',
            dateTime: now,
          ),
        ],
      );
      expect(partialSale.totalPaid, 90);
      expect(partialSale.pendingBalance, 60);
      expect(partialSale.isPendingPayment, isTrue);

      final state = SaleState(salesHistory: [partialSale]);
      expect(state.totalCash, 50);
      expect(state.totalTransfer, 40);
      expect(state.totalPendingApartados, 60);
      expect(state.pendingApartadosCount, 1);
    },
  );

  test(
    'SaleState builds exact discountSummary for combos, bundles and event percent',
    () {
      final now = DateTime(2026, 12, 22);
      const combo = Combo(
        id: 1,
        name: 'Desayuno',
        salePrice: 45,
        items: [
          ComboItem(productId: 1, quantity: 1),
          ComboItem(productId: 2, quantity: 1),
        ],
      );
      const cafe = CartItem(
        productId: 1,
        productName: 'Café',
        unitPrice: 30,
        maxStock: 10,
        quantity: 4,
        bundleQuantity: 3,
        bundlePrice: 75,
      );
      const pan = CartItem(
        productId: 2,
        productName: 'Pan',
        unitPrice: 25,
        maxStock: 10,
        quantity: 1,
      );
      final state = SaleState(
        selectedEvent: SalesEvent(
          id: 1,
          name: 'Feria',
          createdAt: now,
          discountPercent: 10,
        ),
        activeCombos: const [combo],
        cartItems: const {1: cafe, 2: pan},
      );
      // 1 combo ($45, desc $10) + 3 cafés sobrantes en paquete ($75, desc $15) => subtotal $120, evento 10% ($12)
      expect(state.comboSavings, 10);
      expect(state.bundleSavings, 15);
      expect(state.discountAmount, 12);
      expect(state.totalDiscountAmount, 37);
      expect(
        state.discountSummary,
        'Combo Desayuno|10.00\nPaquete Café|15.00\nDescuento evento -10%|12.00',
      );
    },
  );

  test(
    'evaluateCartCombos prefers more distinct products and prefixes multiplier',
    () {
      const combo3 = Combo(
        id: 1,
        name: 'Logos',
        salePrice: 195,
        items: [
          ComboItem(productId: 1, quantity: 1),
          ComboItem(productId: 2, quantity: 1),
          ComboItem(productId: 3, quantity: 1),
        ],
      );
      const combo2 = Combo(
        id: 2,
        name: 'Prueba 2',
        salePrice: 80,
        items: [
          ComboItem(productId: 1, quantity: 1),
          ComboItem(productId: 2, quantity: 1),
        ],
      );
      const cart = {
        1: CartItem(
          productId: 1,
          productName: 'A',
          unitPrice: 100,
          maxStock: 10,
          quantity: 2,
        ),
        2: CartItem(
          productId: 2,
          productName: 'B',
          unitPrice: 100,
          maxStock: 10,
          quantity: 2,
        ),
        3: CartItem(
          productId: 3,
          productName: 'C',
          unitPrice: 30,
          maxStock: 10,
          quantity: 2,
        ),
      };
      final eval = evaluateCartCombos(cart, const [combo2, combo3]);
      expect(eval.appliedCombos.single.name, 'Logos');
      expect(eval.appliedCombos.single.count, 2);
      expect(cart[1]!.regularSubtotal, 200);
      final summary = buildDiscountSummary(
        appliedCombos: eval.appliedCombos,
        appliedBundles: eval.appliedBundles,
        eventDiscountPercent: 0,
        eventDiscountAmount: 0,
      );
      expect(summary, '2× Combo Logos|70.00');
    },
  );

  test('AppValidators validates required text, numbers and percent range', () {
    expect(AppValidators.requiredText('  '), 'Campo requerido');
    expect(AppValidators.requiredText('Pan', 'Requerido'), isNull);
    expect(AppValidators.positiveInt('0'), isNotNull);
    expect(AppValidators.positiveInt('3'), isNull);
    expect(AppValidators.nonNegativeInt('', required: true), 'Requerido');
    expect(AppValidators.nonNegativeInt('0', required: true), isNull);
    expect(AppValidators.nonNegativeInt('-1', required: true), isNotNull);
    expect(AppValidators.positiveNumber('0'), isNotNull);
    expect(AppValidators.positiveNumber('12.5'), isNull);
    expect(AppValidators.nonNegativeNumber(''), isNull);
    expect(AppValidators.nonNegativeNumber('-5'), isNotNull);
    expect(AppValidators.nonNegativeNumber('0'), isNull);
    expect(AppValidators.percentRange(''), isNull);
    expect(AppValidators.percentRange('0'), isNull);
    expect(AppValidators.percentRange('100'), isNull);
    expect(AppValidators.percentRange('-1'), isNotNull);
    expect(AppValidators.percentRange('101'), isNotNull);
  });

  test(
    'filterOverduePendingSales returns only unpaid sales with at least minDays',
    () {
      final now = DateTime(2026, 12, 22);
      final oldPending = Sale(
        id: 1,
        dateTime: DateTime(2026, 12, 18),
        totalAmount: 100,
        paymentMethod: 'Pendiente',
        status: 'Apartado',
      );
      final recentPending = Sale(
        id: 2,
        dateTime: DateTime(2026, 12, 21),
        totalAmount: 80,
        paymentMethod: 'Pendiente',
        status: 'Apartado',
      );
      final oldPaid = Sale(
        id: 3,
        dateTime: DateTime(2026, 12, 10),
        totalAmount: 90,
        paymentMethod: 'Efectivo',
        status: 'Entregado',
      );
      final result = filterOverduePendingSales(
        [oldPending, recentPending, oldPaid],
        minDays: 3,
        now: now,
      );
      expect(result.map((s) => s.id).toList(), [1]);
    },
  );

  test(
    'compareEvents computes deltas and top products by quantity and profit',
    () {
      final prevEvent = SalesEvent(
        id: 1,
        name: 'Venta 1',
        createdAt: DateTime(2026, 12, 15),
      );
      final curEvent = SalesEvent(
        id: 2,
        name: 'Venta 2',
        createdAt: DateTime(2026, 12, 22),
      );
      final prevSales = [
        Sale(
          id: 1,
          dateTime: prevEvent.createdAt,
          totalAmount: 100,
          paymentMethod: 'Efectivo',
        ),
      ];
      final curSales = [
        Sale(
          id: 2,
          dateTime: curEvent.createdAt,
          totalAmount: 150,
          paymentMethod: 'Efectivo',
          items: const [
            SaleItem(
              productId: 1,
              productName: 'Agua',
              quantity: 5,
              unitPrice: 10,
              unitCost: 8,
              subtotal: 50,
            ),
            SaleItem(
              productId: 2,
              productName: 'Pastel',
              quantity: 2,
              unitPrice: 50,
              unitCost: 20,
              subtotal: 100,
            ),
          ],
        ),
      ];
      final cmp = compareEvents(
        currentEvent: curEvent,
        currentSales: curSales,
        previousEvent: prevEvent,
        previousSales: prevSales,
      );
      expect(cmp.collectedDelta, 50);
      expect(cmp.collectedDeltaPercent, 50);
      expect(cmp.topByQuantity?.productName, 'Agua');
      expect(cmp.topByProfit?.productName, 'Pastel');
      expect(cmp.topByProfit?.profit, 60);
    },
  );

  test(
    'calculateOrderShortages subtracts current stock from total ordered',
    () {
      final now = DateTime(2026, 12, 22);
      final orders = [
        Sale(
          id: 1,
          dateTime: now,
          totalAmount: 150,
          status: 'Pedido',
          items: const [
            SaleItem(
              productId: 1,
              productName: 'Pastel',
              quantity: 3,
              unitPrice: 50,
              subtotal: 150,
            ),
          ],
        ),
        Sale(
          id: 2,
          dateTime: now,
          totalAmount: 120,
          status: 'Pedido',
          items: const [
            SaleItem(
              productId: 1,
              productName: 'Pastel',
              quantity: 2,
              unitPrice: 50,
              subtotal: 100,
            ),
            SaleItem(
              productId: 2,
              productName: 'Agua',
              quantity: 2,
              unitPrice: 10,
              subtotal: 20,
            ),
          ],
        ),
      ];
      final result = calculateOrderShortages(orders, {1: 2, 2: 5});
      expect(result.first.productName, 'Pastel');
      expect(result.first.ordered, 5);
      expect(result.first.missing, 3);
      expect(result.last.productName, 'Agua');
      expect(result.last.missing, 0);
    },
  );

  test(
    'AppSettings.needsBackupReminderAt uses firstUsedAt or lastBackupAt',
    () {
      final now = DateTime(2026, 12, 23, 12, 0);
      expect(const AppSettings().needsBackupReminderAt(now), isFalse);
      expect(
        AppSettings(
          firstUsedAt: now.subtract(const Duration(days: 13)),
        ).needsBackupReminderAt(now),
        isFalse,
      );
      expect(
        AppSettings(
          firstUsedAt: now.subtract(const Duration(days: 14)),
        ).needsBackupReminderAt(now),
        isTrue,
      );
      expect(
        AppSettings(
          firstUsedAt: now.subtract(const Duration(days: 30)),
          lastBackupAt: now.subtract(const Duration(days: 5)),
        ).needsBackupReminderAt(now),
        isFalse,
      );
    },
  );

  test('CustomerLoyaltyProgress tracks units, multiple rewards and clamps floor', () {
    const partial = CustomerLoyaltyProgress(
      productId: 1,
      productName: 'Pastel',
      goal: 3,
      reward: '1 gratis',
      boughtUnits: 2,
      redeemedUnits: 0,
    );
    expect(partial.availableUnits, 2);
    expect(partial.canRedeem, isFalse);
    expect(partial.redeemableCount, 0);

    const ready = CustomerLoyaltyProgress(
      productId: 1,
      productName: 'Pastel',
      goal: 3,
      boughtUnits: 7,
      redeemedUnits: 0,
    );
    expect(ready.availableUnits, 7);
    expect(ready.canRedeem, isTrue);
    expect(ready.redeemableCount, 2);

    const afterRedeem = CustomerLoyaltyProgress(
      productId: 1,
      productName: 'Pastel',
      goal: 3,
      boughtUnits: 4,
      redeemedUnits: 3,
    );
    expect(afterRedeem.availableUnits, 1);
    expect(afterRedeem.canRedeem, isFalse);

    const orphan = CustomerLoyaltyProgress(
      productId: 1,
      productName: 'Pastel',
      goal: 3,
      boughtUnits: 1,
      redeemedUnits: 3,
    );
    expect(orphan.availableUnits, 0);
    expect(orphan.canRedeem, isFalse);
  });
}
