import '../../../../core/database/database_helper.dart';
import '../../../../core/result/result.dart';
import '../models/combo_dto.dart';
import '../models/product_dto.dart';

// Fuente de datos local SQLite para el catálogo de productos
class ProductLocalDataSource {
  final DatabaseHelper _dbHelper;
  const ProductLocalDataSource(this._dbHelper);

  Future<Result<List<ProductDto>>> getProducts({String? query, String? category}) async {
    try {
      final db = await _dbHelper.database;
      var whereClause = 'is_active = 1';
      final whereArgs = <Object?>[];

      if (query != null && query.trim().isNotEmpty) {
        whereClause += ' AND (name LIKE ? OR barcode LIKE ?)';
        final pattern = '%${query.trim()}%';
        whereArgs.addAll([pattern, pattern]);
      }
      if (category != null && category != 'Todas') {
        whereClause += ' AND category = ?';
        whereArgs.add(category);
      }

      final rows = await db.query(
        'products',
        where: whereClause,
        whereArgs: whereArgs.isEmpty ? null : whereArgs,
        orderBy: 'id DESC',
      );
      return Success(rows.map(ProductDto.fromMap).toList());
    } catch (_) {
      return const Failure('No se pudo cargar el inventario.');
    }
  }

  Future<Result<int>> insertProduct(ProductDto dto) async {
    try {
      final db = await _dbHelper.database;
      final id = await db.insert('products', dto.toMap());
      return Success(id);
    } catch (_) {
      return const Failure('No se pudo registrar el producto.');
    }
  }

  Future<Result<void>> updateProduct(ProductDto dto) async {
    if (dto.id == null) return const Failure('Identificador de producto inválido.');
    try {
      final db = await _dbHelper.database;
      await db.update('products', dto.toMap(), where: 'id = ?', whereArgs: [dto.id]);
      return const Success(null);
    } catch (_) {
      return const Failure('No se pudo actualizar el producto.');
    }
  }

  // Suma stock, recalcula costo promedio ponderado y registra el movimiento
  Future<Result<void>> addStock({
    required int productId,
    required int quantityAdded,
    required double investmentAmount,
    required String note,
  }) async {
    if (quantityAdded <= 0) return const Failure('La cantidad a agregar debe ser mayor a cero.');
    if (investmentAmount < 0) return const Failure('El costo no puede ser negativo.');
    try {
      final db = await _dbHelper.database;
      await db.transaction((txn) async {
        final rows = await txn.query('products', columns: ['stock', 'cost_price'], where: 'id = ?', whereArgs: [productId]);
        if (rows.isEmpty) throw StateError('Producto no encontrado');
        final currentStock = (rows.first['stock'] as num).toInt();
        final currentCost = (rows.first['cost_price'] as num?)?.toDouble() ?? 0.0;
        final newStock = currentStock + quantityAdded;
        final newCost = newStock > 0 ? ((currentStock * currentCost) + investmentAmount) / newStock : 0.0;
        final batchUnitCost = investmentAmount / quantityAdded;

        await txn.update('products', {'stock': newStock, 'cost_price': newCost}, where: 'id = ?', whereArgs: [productId]);
        await txn.insert('stock_movements', {
          'product_id': productId,
          'quantity_added': quantityAdded,
          'investment_amount': investmentAmount,
          'unit_cost': batchUnitCost,
          'note': note.trim(),
          'created_at': DateTime.now().toIso8601String(),
        });
      });
      return const Success(null);
    } catch (_) {
      return const Failure('No se pudo agregar stock al producto.');
    }
  }

  // Eliminación lógica para conservar integridad del historial de ventas
  Future<Result<void>> deleteProduct(int id) async {
    try {
      final db = await _dbHelper.database;
      await db.update('products', {'is_active': 0}, where: 'id = ?', whereArgs: [id]);
      return const Success(null);
    } catch (_) {
      return const Failure('No se pudo eliminar el producto.');
    }
  }

  Future<Result<List<ComboDto>>> getCombos() async {
    try {
      final db = await _dbHelper.database;
      final rows = await db.query('combos', where: 'is_active = 1', orderBy: 'id DESC');
      final combos = <ComboDto>[];
      for (final row in rows) {
        final comboId = row['id'] as int;
        final itemRows = await db.query('combo_items', where: 'combo_id = ?', whereArgs: [comboId]);
        combos.add(ComboDto.fromMap(row, itemRows));
      }
      return Success(combos);
    } catch (_) {
      return const Failure('No se pudieron cargar los combos.');
    }
  }

  Future<Result<int>> insertCombo(ComboDto dto) async {
    try {
      final db = await _dbHelper.database;
      final id = await db.transaction<int>((txn) async {
        final comboId = await txn.insert('combos', dto.toMap());
        for (final item in dto.items) {
          await txn.insert('combo_items', {'combo_id': comboId, 'product_id': item.productId, 'quantity': item.quantity});
        }
        return comboId;
      });
      return Success(id);
    } catch (_) {
      return const Failure('No se pudo registrar el combo.');
    }
  }

  Future<Result<void>> updateCombo(ComboDto dto) async {
    if (dto.id == null) return const Failure('Identificador de combo inválido.');
    try {
      final db = await _dbHelper.database;
      await db.transaction((txn) async {
        await txn.update('combos', dto.toMap(), where: 'id = ?', whereArgs: [dto.id]);
        await txn.delete('combo_items', where: 'combo_id = ?', whereArgs: [dto.id]);
        for (final item in dto.items) {
          await txn.insert('combo_items', {'combo_id': dto.id, 'product_id': item.productId, 'quantity': item.quantity});
        }
      });
      return const Success(null);
    } catch (_) {
      return const Failure('No se pudo actualizar el combo.');
    }
  }

  Future<Result<void>> deleteCombo(int id) async {
    try {
      final db = await _dbHelper.database;
      await db.update('combos', {'is_active': 0}, where: 'id = ?', whereArgs: [id]);
      return const Success(null);
    } catch (_) {
      return const Failure('No se pudo eliminar el combo.');
    }
  }
}
