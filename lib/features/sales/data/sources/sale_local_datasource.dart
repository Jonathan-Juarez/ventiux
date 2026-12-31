import '../../../../core/database/database_helper.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/cart_item.dart';
import '../models/sale_dto.dart';
import '../models/sales_event_dto.dart';

// Fuente de datos local SQLite para jornadas, gastos y ventas con transacciones atómicas
class SaleLocalDataSource {
  final DatabaseHelper _dbHelper;
  const SaleLocalDataSource(this._dbHelper);

  Future<Result<List<SalesEventDto>>> getEvents() async {
    try {
      final db = await _dbHelper.database;
      final eventsData = await db.query('sales_events', orderBy: 'created_at DESC');
      final events = <SalesEventDto>[];

      for (final ev in eventsData) {
        final evId = ev['id'] as int;
        final expensesData = await db.query(
          'event_expenses',
          where: 'event_id = ?',
          whereArgs: [evId],
          orderBy: 'date_time DESC',
        );
        final expenses = expensesData.map(EventExpenseDto.fromMap).toList();
        events.add(SalesEventDto.fromMap(ev, expenses: expenses));
      }
      return Success(events);
    } catch (_) {
      return const Failure('No se pudieron cargar las jornadas de venta.');
    }
  }

  Future<Result<int>> createEvent(SalesEventDto dto) async {
    try {
      final db = await _dbHelper.database;
      final id = await db.insert('sales_events', dto.toMap());
      return Success(id);
    } catch (_) {
      return const Failure('No se pudo crear la jornada.');
    }
  }

  Future<Result<void>> updateEvent(SalesEventDto dto) async {
    if (dto.id == null) return const Failure('Identificador de jornada inválido.');
    try {
      final db = await _dbHelper.database;
      await db.update('sales_events', dto.toMap(), where: 'id = ?', whereArgs: [dto.id]);
      return const Success(null);
    } catch (_) {
      return const Failure('No se pudo actualizar la jornada.');
    }
  }

  // Elimina la jornada junto con sus gastos y ventas restituyendo el stock vendido
  Future<Result<void>> deleteEvent(int eventId) async {
    try {
      final db = await _dbHelper.database;
      await db.transaction((txn) async {
        final sales = await txn.query('sales', where: 'event_id = ?', whereArgs: [eventId]);
        for (final s in sales) {
          final saleId = s['id'] as int;
          final items = await txn.query('sale_items', where: 'sale_id = ?', whereArgs: [saleId]);
          for (final it in items) {
            await txn.rawUpdate(
              'UPDATE products SET stock = stock + ? WHERE id = ?',
              [it['quantity'], it['product_id']],
            );
          }
        }
        await txn.delete('event_expenses', where: 'event_id = ?', whereArgs: [eventId]);
        await txn.delete('sales', where: 'event_id = ?', whereArgs: [eventId]);
        await txn.delete('sales_events', where: 'id = ?', whereArgs: [eventId]);
      });
      return const Success(null);
    } catch (_) {
      return const Failure('No se pudo eliminar la jornada.');
    }
  }

  Future<Result<void>> addExpense(EventExpenseDto dto) async {
    try {
      final db = await _dbHelper.database;
      await db.insert('event_expenses', dto.toMap());
      return const Success(null);
    } catch (_) {
      return const Failure('No se pudo registrar el gasto.');
    }
  }

  Future<Result<void>> updateExpense(EventExpenseDto dto) async {
    if (dto.id == null) return const Failure('Identificador de gasto inválido.');
    try {
      final db = await _dbHelper.database;
      await db.update('event_expenses', dto.toMap(), where: 'id = ?', whereArgs: [dto.id]);
      return const Success(null);
    } catch (_) {
      return const Failure('No se pudo actualizar el gasto.');
    }
  }

  Future<Result<void>> deleteExpense(int expenseId) async {
    try {
      final db = await _dbHelper.database;
      await db.delete('event_expenses', where: 'id = ?', whereArgs: [expenseId]);
      return const Success(null);
    } catch (_) {
      return const Failure('No se pudo eliminar el gasto.');
    }
  }

  Future<Result<List<SaleDto>>> getSales({int? eventId}) async {
    try {
      final db = await _dbHelper.database;
      final salesData = await db.query(
        'sales',
        where: eventId != null ? 'event_id = ?' : null,
        whereArgs: eventId != null ? [eventId] : null,
        orderBy: 'date_time DESC',
      );
      final salesList = <SaleDto>[];

      for (final s in salesData) {
        final saleId = s['id'] as int;
        final itemsData = await db.query('sale_items', where: 'sale_id = ?', whereArgs: [saleId]);
        final items = itemsData.map(SaleItemDto.fromMap).toList();
        final paymentsData = await db.query(
          'sale_payments',
          where: 'sale_id = ?',
          whereArgs: [saleId],
          orderBy: 'date_time ASC',
        );
        final payments = paymentsData.map(SalePaymentDto.fromMap).toList();
        salesList.add(SaleDto.fromMap(s, items: items, payments: payments));
      }
      return Success(salesList);
    } catch (_) {
      return const Failure('No se pudo cargar el historial de cobros.');
    }
  }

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
  }) async {
    try {
      final db = await _dbHelper.database;
      final saleId = await db.transaction<int>((txn) async {
        final nowIso = DateTime.now().toIso8601String();
        final id = await txn.insert('sales', {
          'event_id': eventId,
          'customer_id': customerId,
          'customer_name': customerName,
          'date_time': nowIso,
          'total_amount': totalAmount,
          'discount_amount': discountAmount,
          'discount_summary': discountSummary,
          'extra_profit': extraProfit,
          'payment_method': paymentMethod,
          'status': status,
          'notes': notes,
        });

        for (final item in items) {
          final productRows = await txn.query('products', columns: ['cost_price'], where: 'id = ?', whereArgs: [item.productId]);
          final unitCost = productRows.isNotEmpty ? ((productRows.first['cost_price'] as num?)?.toDouble() ?? 0.0) : 0.0;
          await txn.insert('sale_items', {
            'sale_id': id,
            'product_id': item.productId,
            'product_name': item.productName,
            'quantity': item.quantity,
            'unit_price': item.unitPrice,
            'unit_cost': unitCost,
            'subtotal': item.regularSubtotal,
          });
          if (status != 'Pedido') {
            await txn.rawUpdate(
              'UPDATE products SET stock = stock - ? WHERE id = ?',
              [item.quantity, item.productId],
            );
          }
        }

        for (final gift in loyaltyGifts) {
          if (gift.giftQty <= 0) continue;
          final isLoyalty = gift.unitsRedeemed > 0;
          final productRows = await txn.query('products', columns: ['cost_price'], where: 'id = ?', whereArgs: [gift.productId]);
          final unitCost = productRows.isNotEmpty ? ((productRows.first['cost_price'] as num?)?.toDouble() ?? 0.0) : 0.0;
          await txn.insert('sale_items', {
            'sale_id': id,
            'product_id': gift.productId,
            'product_name': isLoyalty ? '${gift.productName} (Regalo · Lealtad)' : '${gift.productName} (Regalo)',
            'quantity': gift.giftQty,
            'unit_price': 0.0,
            'unit_cost': unitCost,
            'subtotal': 0.0,
          });
          if (status != 'Pedido') {
            await txn.rawUpdate(
              'UPDATE products SET stock = stock - ? WHERE id = ?',
              [gift.giftQty, gift.productId],
            );
          }
          if (customerId != null && isLoyalty) {
            await txn.insert('customer_loyalty_redemptions', {
              'customer_id': customerId,
              'product_id': gift.sourceProductId ?? gift.productId,
              'sale_id': id,
              'units_redeemed': gift.unitsRedeemed,
              'reward_note': gift.rewardNote,
              'created_at': nowIso,
            });
          }
        }

        final paid = initialPaidAmount ?? (paymentMethod.toLowerCase() == 'pendiente' ? 0.0 : totalAmount);
        if (paid > 0 && paymentMethod.toLowerCase() != 'pendiente') {
          await txn.insert('sale_payments', {
            'sale_id': id,
            'amount': paid > totalAmount ? totalAmount : paid,
            'payment_method': paymentMethod,
            'date_time': nowIso,
            'note': paid >= totalAmount - 0.009 ? 'Pago completo' : 'Abono inicial',
            'fee_amount': initialFeeAmount > 0 ? initialFeeAmount : 0.0,
          });
        }
        return id;
      });
      return Success(saleId);
    } catch (_) {
      return const Failure('No se pudo registrar el cobro.');
    }
  }

  Future<Result<void>> addSalePayment({
    required int saleId,
    required double amount,
    required String paymentMethod,
    double feeAmount = 0.0,
    String? note,
    bool markDelivered = false,
  }) async {
    if (amount <= 0) return const Failure('El monto del abono debe ser mayor a cero.');
    try {
      final db = await _dbHelper.database;
      await db.transaction((txn) async {
        await txn.insert('sale_payments', {
          'sale_id': saleId,
          'amount': amount,
          'payment_method': paymentMethod,
          'date_time': DateTime.now().toIso8601String(),
          'note': note?.trim().isNotEmpty == true ? note!.trim() : null,
          'fee_amount': feeAmount > 0 ? feeAmount : 0.0,
        });
        final updates = <String, Object?>{'payment_method': paymentMethod};
        if (markDelivered) updates['status'] = 'Entregado';
        await txn.update('sales', updates, where: 'id = ?', whereArgs: [saleId]);
      });
      return const Success(null);
    } catch (_) {
      return const Failure('No se pudo registrar el abono.');
    }
  }

  // Edita una venta completa recalculando stock, conservando unit_cost previo y ajustando sobrepagos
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
  }) async {
    if (items.isEmpty) return const Failure('El ticket debe tener al menos un producto.');
    try {
      final db = await _dbHelper.database;
      await db.transaction((txn) async {
        final oldItems = await txn.query('sale_items', where: 'sale_id = ?', whereArgs: [saleId]);
        final oldCosts = <int, double>{};
        for (final it in oldItems) {
          final pid = (it['product_id'] as num).toInt();
          oldCosts[pid] = (it['unit_cost'] as num?)?.toDouble() ?? 0.0;
          await txn.rawUpdate('UPDATE products SET stock = stock + ? WHERE id = ?', [it['quantity'], pid]);
        }

        await txn.delete('sale_items', where: 'sale_id = ?', whereArgs: [saleId]);
        for (final item in items) {
          double unitCost;
          if (oldCosts.containsKey(item.productId)) {
            unitCost = oldCosts[item.productId]!;
          } else {
            final pRows = await txn.query('products', columns: ['cost_price'], where: 'id = ?', whereArgs: [item.productId]);
            unitCost = pRows.isNotEmpty ? ((pRows.first['cost_price'] as num?)?.toDouble() ?? 0.0) : 0.0;
          }
          await txn.insert('sale_items', {
            'sale_id': saleId,
            'product_id': item.productId,
            'product_name': item.productName,
            'quantity': item.quantity,
            'unit_price': item.unitPrice,
            'unit_cost': unitCost,
            'subtotal': item.regularSubtotal,
          });
          await txn.rawUpdate('UPDATE products SET stock = stock - ? WHERE id = ?', [item.quantity, item.productId]);
        }

        // Recorta pagos existentes de más reciente a más antiguo si el nuevo total quedó menor
        final payments = await txn.query('sale_payments', where: 'sale_id = ?', whereArgs: [saleId], orderBy: 'date_time DESC, id DESC');
        final paidTotal = payments.fold<double>(0.0, (sum, p) => sum + ((p['amount'] as num).toDouble()));
        if (paidTotal > totalAmount) {
          var excess = paidTotal - totalAmount;
          for (final p in payments) {
            if (excess <= 0.001) break;
            final pid = p['id'] as int;
            final amt = (p['amount'] as num).toDouble();
            if (amt <= excess + 0.001) {
              await txn.delete('sale_payments', where: 'id = ?', whereArgs: [pid]);
              excess -= amt;
            } else {
              await txn.update('sale_payments', {'amount': amt - excess}, where: 'id = ?', whereArgs: [pid]);
              excess = 0;
            }
          }
        }

        await txn.update(
          'sales',
          {
            'customer_name': customerName,
            'status': status,
            'payment_method': paymentMethod,
            'notes': notes,
            'total_amount': totalAmount,
            'discount_amount': discountAmount,
            'discount_summary': discountSummary,
            'extra_profit': extraProfit,
          },
          where: 'id = ?',
          whereArgs: [saleId],
        );
      });
      return const Success(null);
    } catch (_) {
      return const Failure('No se pudo actualizar la venta.');
    }
  }

  Future<Result<void>> updateSaleStatus(int saleId, String status, {String? paymentMethod}) async {
    try {
      final db = await _dbHelper.database;
      String? stockError;
      await db.transaction((txn) async {
        final rows = await txn.query('sales', columns: ['status'], where: 'id = ?', whereArgs: [saleId]);
        final previousStatus = rows.isNotEmpty ? (rows.first['status'] as String?) : null;
        if (previousStatus == 'Pedido' && status != 'Pedido') {
          final items = await txn.query('sale_items', where: 'sale_id = ?', whereArgs: [saleId]);
          for (final it in items) {
            final needed = (it['quantity'] as num).toInt();
            final pRows = await txn.query('products', columns: ['stock', 'name'], where: 'id = ?', whereArgs: [it['product_id']]);
            final available = pRows.isNotEmpty ? ((pRows.first['stock'] as num?)?.toInt() ?? 0) : 0;
            if (available < needed) {
              final name = pRows.isNotEmpty ? ((pRows.first['name'] as String?) ?? 'producto') : 'producto';
              stockError = 'No hay stock suficiente de "$name" para entregar este pedido.';
              return;
            }
          }
          for (final it in items) {
            await txn.rawUpdate(
              'UPDATE products SET stock = stock - ? WHERE id = ?',
              [it['quantity'], it['product_id']],
            );
          }
        }
        final data = <String, Object?>{'status': status};
        if (paymentMethod != null && paymentMethod.isNotEmpty) {
          data['payment_method'] = paymentMethod;
        }
        await txn.update('sales', data, where: 'id = ?', whereArgs: [saleId]);
      });
      if (stockError != null) return Failure(stockError!);
      return const Success(null);
    } catch (_) {
      return const Failure('No se pudo actualizar el estado del ticket.');
    }
  }

  Future<Result<void>> updateSaleDetails({required int saleId, required String customerName, required String paymentMethod, String? notes}) async {
    try {
      final db = await _dbHelper.database;
      await db.update(
        'sales',
        {'customer_name': customerName, 'payment_method': paymentMethod, 'notes': notes},
        where: 'id = ?',
        whereArgs: [saleId],
      );
      return const Success(null);
    } catch (_) {
      return const Failure('No se pudo actualizar el ticket.');
    }
  }

  // Elimina el ticket y devuelve las cantidades vendidas solo si descontó stock
  Future<Result<void>> deleteSale(int saleId) async {
    try {
      final db = await _dbHelper.database;
      await db.transaction((txn) async {
        final rows = await txn.query('sales', columns: ['status', 'customer_id'], where: 'id = ?', whereArgs: [saleId]);
        final previousStatus = rows.isNotEmpty ? (rows.first['status'] as String?) : null;
        final customerId = rows.isNotEmpty ? (rows.first['customer_id'] as int?) : null;
        final items = await txn.query('sale_items', where: 'sale_id = ?', whereArgs: [saleId]);
        if (previousStatus != 'Pedido') {
          for (final it in items) {
            await txn.rawUpdate(
              'UPDATE products SET stock = stock + ? WHERE id = ?',
              [it['quantity'], it['product_id']],
            );
          }
        }
        await txn.delete('customer_loyalty_redemptions', where: 'sale_id = ?', whereArgs: [saleId]);
        await txn.delete('sale_items', where: 'sale_id = ?', whereArgs: [saleId]);
        await txn.delete('sales', where: 'id = ?', whereArgs: [saleId]);

        // Recorta canjes de lealtad excedentes si la venta eliminada dejó menos unidades compradas
        if (customerId != null && previousStatus != 'Pedido') {
          final productIds = {for (final it in items) (it['product_id'] as num).toInt()};
          for (final pid in productIds) {
            final boughtRes = await txn.rawQuery('''
              SELECT COALESCE(SUM(si.quantity), 0) AS total
              FROM sale_items si
              INNER JOIN sales s ON s.id = si.sale_id
              WHERE s.customer_id = ? AND si.product_id = ? AND s.status != 'Pedido' AND si.unit_price > 0
            ''', [customerId, pid]);
            final boughtTotal = (boughtRes.first['total'] as num?)?.toInt() ?? 0;
            final redemptions = await txn.query(
              'customer_loyalty_redemptions',
              where: 'customer_id = ? AND product_id = ?',
              whereArgs: [customerId, pid],
              orderBy: 'id DESC',
            );
            var redeemedTotal = redemptions.fold<int>(0, (s, r) => s + ((r['units_redeemed'] as num?)?.toInt() ?? 0));
            for (final r in redemptions) {
              if (redeemedTotal <= boughtTotal) break;
              final units = (r['units_redeemed'] as num?)?.toInt() ?? 0;
              await txn.delete('customer_loyalty_redemptions', where: 'id = ?', whereArgs: [r['id']]);
              redeemedTotal -= units;
            }
          }
        }
      });
      return const Success(null);
    } catch (_) {
      return const Failure('No se pudo eliminar el ticket.');
    }
  }

  // Consulta los sellos canjeados en un ticket para mostrar trazabilidad clara
  Future<List<({String productName, int unitsRedeemed})>> getLoyaltyRedemptionsForSale(int saleId) async {
    try {
      final db = await _dbHelper.database;
      final rows = await db.rawQuery('''
        SELECT p.name AS product_name, r.units_redeemed
        FROM customer_loyalty_redemptions r
        LEFT JOIN products p ON p.id = r.product_id
        WHERE r.sale_id = ?
        ORDER BY r.id ASC
      ''', [saleId]);
      return [
        for (final r in rows)
          (
            productName: (r['product_name'] as String?) ?? 'Producto',
            unitsRedeemed: (r['units_redeemed'] as num?)?.toInt() ?? 0,
          ),
      ];
    } catch (_) {
      return const [];
    }
  }
}
