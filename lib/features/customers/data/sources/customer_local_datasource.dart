import '../../../../core/database/database_helper.dart';
import '../../../../core/result/result.dart';
import '../../../sales/data/models/sale_dto.dart';
import '../../../sales/domain/entities/sale.dart';
import '../../domain/entities/customer.dart';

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
}
