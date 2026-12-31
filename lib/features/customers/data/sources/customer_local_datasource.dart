import '../../../../core/database/database_helper.dart';
import '../../../../core/result/result.dart';
import '../../../sales/data/models/sale_dto.dart';
import '../../../sales/domain/entities/sale.dart';
import '../../domain/entities/customer.dart';

class CustomerLoyaltyProgress {
  final int productId;
  final String productName;
  final int goal;
  final String? reward;
  final int boughtUnits;
  final int redeemedUnits;

  const CustomerLoyaltyProgress({
    required this.productId,
    required this.productName,
    required this.goal,
    this.reward,
    required this.boughtUnits,
    required this.redeemedUnits,
  });

  int get availableUnits => (boughtUnits - redeemedUnits).clamp(0, boughtUnits);
  int get redeemableCount => goal > 0 ? availableUnits ~/ goal : 0;
  bool get canRedeem => availableUnits >= goal;
  double get progressRatio => goal > 0 ? (availableUnits / goal).clamp(0.0, 1.0) : 0.0;
}

// Fuente local SQLite para clientes frecuentes y consulta de su historial de ventas
class CustomerLocalDataSource {
  final DatabaseHelper _dbHelper;
  const CustomerLocalDataSource(this._dbHelper);

  Future<Result<List<Customer>>> getAll() async {
    try {
      final db = await _dbHelper.database;
      final rows = await db.query('customers', orderBy: 'LOWER(name) ASC');
      return Success(rows.map(Customer.fromMap).toList());
    } catch (_) {
      return const Failure('No se pudieron cargar los clientes frecuentes.');
    }
  }

  Future<Result<int>> create(Customer customer) async {
    try {
      final db = await _dbHelper.database;
      final id = await db.insert('customers', customer.toMap());
      return Success(id);
    } catch (_) {
      return const Failure('No se pudo guardar el cliente.');
    }
  }

  Future<Result<void>> update(Customer customer) async {
    if (customer.id == null) return const Failure('Identificador de cliente inválido.');
    try {
      final db = await _dbHelper.database;
      await db.update('customers', customer.toMap(), where: 'id = ?', whereArgs: [customer.id]);
      return const Success(null);
    } catch (_) {
      return const Failure('No se pudo actualizar el cliente.');
    }
  }

  Future<Result<void>> delete(int id) async {
    try {
      final db = await _dbHelper.database;
      await db.transaction((txn) async {
        await txn.update('sales', {'customer_id': null}, where: 'customer_id = ?', whereArgs: [id]);
        await txn.delete('customers', where: 'id = ?', whereArgs: [id]);
      });
      return const Success(null);
    } catch (_) {
      return const Failure('No se pudo eliminar el cliente.');
    }
  }

  // Incluye tickets vinculados por customer_id y tickets previos con el mismo nombre
  Future<Result<List<Sale>>> getSalesForCustomer(Customer customer) async {
    try {
      final db = await _dbHelper.database;
      final normalizedName = customer.name.trim().toLowerCase();
      final salesData = await db.query(
        'sales',
        where: customer.id != null ? 'customer_id = ? OR LOWER(TRIM(customer_name)) = ?' : 'LOWER(TRIM(customer_name)) = ?',
        whereArgs: customer.id != null ? [customer.id, normalizedName] : [normalizedName],
        orderBy: 'date_time DESC',
      );
      final sales = <Sale>[];
      for (final s in salesData) {
        final saleId = s['id'] as int;
        final itemsData = await db.query('sale_items', where: 'sale_id = ?', whereArgs: [saleId]);
        final paymentsData = await db.query('sale_payments', where: 'sale_id = ?', whereArgs: [saleId], orderBy: 'date_time ASC');
        sales.add(
          SaleDto.fromMap(
            s,
            items: itemsData.map(SaleItemDto.fromMap).toList(),
            payments: paymentsData.map(SalePaymentDto.fromMap).toList(),
          ).toEntity(),
        );
      }
      return Success(sales);
    } catch (_) {
      return const Failure('No se pudo cargar el historial del cliente.');
    }
  }

  Future<Result<List<CustomerLoyaltyProgress>>> getLoyaltyProgressForCustomer(Customer customer) async {
    if (customer.id == null) return const Success([]);
    try {
      final db = await _dbHelper.database;
      final products = await db.query(
        'products',
        columns: ['id', 'name', 'loyalty_goal', 'loyalty_reward'],
        where: 'loyalty_goal IS NOT NULL AND loyalty_goal >= 2 AND is_active = 1',
      );
      if (products.isEmpty) return const Success([]);

      final normalizedName = customer.name.trim().toLowerCase();
      final boughtRows = await db.rawQuery('''
        SELECT si.product_id, SUM(si.quantity) AS total_qty
        FROM sale_items si
        INNER JOIN sales s ON s.id = si.sale_id
        WHERE s.status != 'Pedido' AND si.unit_price > 0
          AND (s.customer_id = ? OR LOWER(TRIM(s.customer_name)) = ?)
        GROUP BY si.product_id
      ''', [customer.id, normalizedName]);
      final boughtByProduct = {
        for (final r in boughtRows) (r['product_id'] as num).toInt(): (r['total_qty'] as num?)?.toInt() ?? 0,
      };

      final redeemedRows = await db.rawQuery('''
        SELECT product_id, SUM(units_redeemed) AS total_redeemed
        FROM customer_loyalty_redemptions
        WHERE customer_id = ?
        GROUP BY product_id
      ''', [customer.id]);
      final redeemedByProduct = {
        for (final r in redeemedRows) (r['product_id'] as num).toInt(): (r['total_redeemed'] as num?)?.toInt() ?? 0,
      };

      final cards = <CustomerLoyaltyProgress>[];
      for (final p in products) {
        final pid = (p['id'] as num).toInt();
        final bought = boughtByProduct[pid] ?? 0;
        if (bought <= 0) continue;
        cards.add(
          CustomerLoyaltyProgress(
            productId: pid,
            productName: (p['name'] as String?) ?? '',
            goal: (p['loyalty_goal'] as num).toInt(),
            reward: p['loyalty_reward'] as String?,
            boughtUnits: bought,
            redeemedUnits: redeemedByProduct[pid] ?? 0,
          ),
        );
      }
      cards.sort((a, b) => b.progressRatio.compareTo(a.progressRatio));
      return Success(cards);
    } catch (_) {
      return const Failure('No se pudo cargar la tarjeta de lealtad.');
    }
  }

  Future<Result<void>> redeemLoyaltyReward({
    required int customerId,
    required int productId,
    required int unitsRedeemed,
    String? rewardNote,
  }) async {
    if (unitsRedeemed <= 0) return const Failure('Meta inválida para canje.');
    try {
      final db = await _dbHelper.database;
      await db.insert('customer_loyalty_redemptions', {
        'customer_id': customerId,
        'product_id': productId,
        'units_redeemed': unitsRedeemed,
        'reward_note': rewardNote,
        'created_at': DateTime.now().toIso8601String(),
      });
      return const Success(null);
    } catch (_) {
      return const Failure('No se pudo registrar el canje.');
    }
  }

  Future<Result<void>> undoLastRedemption({required int customerId, required int productId}) async {
    try {
      final db = await _dbHelper.database;
      final rows = await db.query(
        'customer_loyalty_redemptions',
        columns: ['id'],
        where: 'customer_id = ? AND product_id = ?',
        whereArgs: [customerId, productId],
        orderBy: 'id DESC',
        limit: 1,
      );
      if (rows.isEmpty) return const Failure('No hay canjes previos para deshacer.');
      await db.delete('customer_loyalty_redemptions', where: 'id = ?', whereArgs: [rows.first['id']]);
      return const Success(null);
    } catch (_) {
      return const Failure('No se pudo deshacer el canje.');
    }
  }
}
