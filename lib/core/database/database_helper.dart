import 'dart:io';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

// Infraestructura SQLite centralizada desacoplada de entidades de dominio
class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;
  static const _legacyFileName = 'food_sales.db';
  String _dbFileName = _legacyFileName;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB(_dbFileName);
    return _database!;
  }

  Future<String> get databaseFilePath async => join(await getDatabasesPath(), _dbFileName);

  // Aísla una base de datos SQLite por cuenta migrando el archivo previo una sola vez
  Future<void> switchUser(String? userId) async {
    final safeId = (userId ?? '').replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '');
    final targetName = safeId.isEmpty ? _legacyFileName : 'food_sales_$safeId.db';
    if (targetName == _dbFileName) return;

    await closeDatabase();
    if (safeId.isNotEmpty) {
      final dbDir = await getDatabasesPath();
      final legacyFile = File(join(dbDir, _legacyFileName));
      final targetFile = File(join(dbDir, targetName));
      if (!await targetFile.exists() && await legacyFile.exists()) {
        await legacyFile.rename(targetFile.path);
      }
    }
    _dbFileName = targetName;
  }

  Future<void> deleteUserDatabase(String userId) async {
    final safeId = userId.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '');
    if (safeId.isEmpty) return;
    final targetName = 'food_sales_$safeId.db';
    if (_dbFileName == targetName) await closeDatabase();
    final dbDir = await getDatabasesPath();
    final targetFile = File(join(dbDir, targetName));
    if (await targetFile.exists()) await targetFile.delete();
  }

  Future<void> closeDatabase() async {
    await _database?.close();
    _database = null;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);
    return openDatabase(path, version: 15, onCreate: _createDB, onUpgrade: _onUpgrade);
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE products (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        description TEXT,
        category TEXT NOT NULL,
        cost_price REAL NOT NULL DEFAULT 0.0,
        sale_price REAL NOT NULL,
        stock INTEGER NOT NULL,
        min_stock INTEGER NOT NULL DEFAULT 5,
        unit TEXT NOT NULL DEFAULT 'unidad',
        barcode TEXT,
        image_path TEXT,
        bundle_quantity INTEGER,
        bundle_price REAL,
        loyalty_goal INTEGER,
        loyalty_reward TEXT,
        is_active INTEGER NOT NULL DEFAULT 1
      )
    ''');

    await db.execute('''
      CREATE TABLE sales_events (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        description TEXT,
        created_at TEXT NOT NULL,
        is_active INTEGER NOT NULL DEFAULT 1,
        discount_percent REAL NOT NULL DEFAULT 0.0,
        cash_counted REAL
      )
    ''');

    await db.execute('''
      CREATE TABLE event_expenses (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        event_id INTEGER NOT NULL,
        description TEXT NOT NULL,
        amount REAL NOT NULL,
        date_time TEXT NOT NULL,
        FOREIGN KEY (event_id) REFERENCES sales_events (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE sales (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        event_id INTEGER,
        customer_id INTEGER,
        customer_name TEXT,
        date_time TEXT NOT NULL,
        total_amount REAL NOT NULL,
        discount_amount REAL NOT NULL DEFAULT 0.0,
        discount_summary TEXT,
        extra_profit REAL NOT NULL DEFAULT 0.0,
        payment_method TEXT NOT NULL,
        status TEXT NOT NULL DEFAULT 'Entregado',
        notes TEXT,
        FOREIGN KEY (event_id) REFERENCES sales_events (id) ON DELETE SET NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE sale_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        sale_id INTEGER NOT NULL,
        product_id INTEGER NOT NULL,
        product_name TEXT NOT NULL,
        quantity INTEGER NOT NULL,
        unit_price REAL NOT NULL,
        unit_cost REAL NOT NULL DEFAULT 0.0,
        subtotal REAL NOT NULL,
        FOREIGN KEY (sale_id) REFERENCES sales (id) ON DELETE CASCADE,
        FOREIGN KEY (product_id) REFERENCES products (id)
      )
    ''');

    await db.execute('''
      CREATE TABLE stock_movements (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        product_id INTEGER NOT NULL,
        quantity_added INTEGER NOT NULL,
        investment_amount REAL NOT NULL DEFAULT 0.0,
        unit_cost REAL NOT NULL DEFAULT 0.0,
        note TEXT NOT NULL,
        created_at TEXT NOT NULL,
        FOREIGN KEY (product_id) REFERENCES products (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE sale_payments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        sale_id INTEGER NOT NULL,
        amount REAL NOT NULL,
        payment_method TEXT NOT NULL,
        date_time TEXT NOT NULL,
        note TEXT,
        fee_amount REAL NOT NULL DEFAULT 0.0,
        FOREIGN KEY (sale_id) REFERENCES sales (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE combos (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        description TEXT,
        sale_price REAL NOT NULL,
        is_active INTEGER NOT NULL DEFAULT 1
      )
    ''');

    await db.execute('''
      CREATE TABLE combo_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        combo_id INTEGER NOT NULL,
        product_id INTEGER NOT NULL,
        quantity INTEGER NOT NULL,
        FOREIGN KEY (combo_id) REFERENCES combos (id) ON DELETE CASCADE,
        FOREIGN KEY (product_id) REFERENCES products (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE customers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        phone TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE customer_loyalty_redemptions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        customer_id INTEGER NOT NULL,
        product_id INTEGER NOT NULL,
        sale_id INTEGER,
        units_redeemed INTEGER NOT NULL,
        reward_note TEXT,
        created_at TEXT NOT NULL,
        FOREIGN KEY (customer_id) REFERENCES customers (id) ON DELETE CASCADE,
        FOREIGN KEY (product_id) REFERENCES products (id) ON DELETE CASCADE,
        FOREIGN KEY (sale_id) REFERENCES sales (id) ON DELETE CASCADE
      )
    ''');

    await db.insert('sales_events', {
      'name': 'Venta 1',
      'description': 'Jornada inicial de venta de alimentos',
      'created_at': DateTime.now().toIso8601String(),
      'is_active': 1,
    });
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS sales_events (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL,
          description TEXT,
          created_at TEXT NOT NULL,
          is_active INTEGER NOT NULL DEFAULT 1
        )
      ''');

      await db.execute('''
        CREATE TABLE IF NOT EXISTS event_expenses (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          event_id INTEGER NOT NULL,
          description TEXT NOT NULL,
          amount REAL NOT NULL,
          date_time TEXT NOT NULL,
          FOREIGN KEY (event_id) REFERENCES sales_events (id) ON DELETE CASCADE
        )
      ''');

      try {
        await db.execute('ALTER TABLE sales ADD COLUMN event_id INTEGER');
      } catch (_) {}

      final events = await db.query('sales_events');
      if (events.isEmpty) {
        final eventId = await db.insert('sales_events', {
          'name': 'Venta 1',
          'description': 'Jornada inicial de venta',
          'created_at': DateTime.now().toIso8601String(),
          'is_active': 1,
        });
        await db.update('sales', {'event_id': eventId}, where: 'event_id IS NULL');
      }
    }

    if (oldVersion < 3) {
      try {
        await db.execute('ALTER TABLE sales ADD COLUMN customer_name TEXT');
      } catch (_) {}
    }

    if (oldVersion < 4) {
      try {
        await db.execute("ALTER TABLE sales ADD COLUMN status TEXT NOT NULL DEFAULT 'Entregado'");
      } catch (_) {}
    }

    if (oldVersion < 5) {
      try {
        await db.execute('ALTER TABLE sale_items ADD COLUMN unit_cost REAL NOT NULL DEFAULT 0.0');
      } catch (_) {}
      await db.execute('''
        CREATE TABLE IF NOT EXISTS stock_movements (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          product_id INTEGER NOT NULL,
          quantity_added INTEGER NOT NULL,
          investment_amount REAL NOT NULL DEFAULT 0.0,
          unit_cost REAL NOT NULL DEFAULT 0.0,
          note TEXT NOT NULL,
          created_at TEXT NOT NULL,
          FOREIGN KEY (product_id) REFERENCES products (id) ON DELETE CASCADE
        )
      ''');
    }

    if (oldVersion < 6) {
      try {
        await db.execute('ALTER TABLE products ADD COLUMN image_path TEXT');
      } catch (_) {}
    }

    if (oldVersion < 7) {
      for (final sql in [
        'ALTER TABLE products ADD COLUMN bundle_quantity INTEGER',
        'ALTER TABLE products ADD COLUMN bundle_price REAL',
        'ALTER TABLE sales_events ADD COLUMN discount_percent REAL NOT NULL DEFAULT 0.0',
        'ALTER TABLE sales ADD COLUMN discount_amount REAL NOT NULL DEFAULT 0.0',
      ]) {
        try {
          await db.execute(sql);
        } catch (_) {}
      }
    }

    if (oldVersion < 8) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS combos (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL,
          description TEXT,
          sale_price REAL NOT NULL,
          is_active INTEGER NOT NULL DEFAULT 1
        )
      ''');
      await db.execute('''
        CREATE TABLE IF NOT EXISTS combo_items (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          combo_id INTEGER NOT NULL,
          product_id INTEGER NOT NULL,
          quantity INTEGER NOT NULL,
          FOREIGN KEY (combo_id) REFERENCES combos (id) ON DELETE CASCADE,
          FOREIGN KEY (product_id) REFERENCES products (id) ON DELETE CASCADE
        )
      ''');
    }

    if (oldVersion < 9) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS sale_payments (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          sale_id INTEGER NOT NULL,
          amount REAL NOT NULL,
          payment_method TEXT NOT NULL,
          date_time TEXT NOT NULL,
          note TEXT,
          FOREIGN KEY (sale_id) REFERENCES sales (id) ON DELETE CASCADE
        )
      ''');
      // Migra ventas previas ya pagadas como un pago único para conservar históricos
      final existingSales = await db.query('sales');
      for (final s in existingSales) {
        final method = (s['payment_method'] as String?) ?? 'Efectivo';
        final amount = ((s['total_amount'] as num?) ?? 0.0).toDouble();
        if (method.toLowerCase() == 'pendiente' || amount <= 0) continue;
        final saleId = s['id'] as int;
        final existingPayments = await db.query('sale_payments', where: 'sale_id = ?', whereArgs: [saleId]);
        if (existingPayments.isNotEmpty) continue;
        await db.insert('sale_payments', {
          'sale_id': saleId,
          'amount': amount,
          'payment_method': method,
          'date_time': (s['date_time'] as String?) ?? DateTime.now().toIso8601String(),
          'note': 'Pago registrado',
        });
      }
    }

    if (oldVersion < 10) {
      try {
        await db.execute('ALTER TABLE sales ADD COLUMN discount_summary TEXT');
      } catch (_) {}
    }

    if (oldVersion < 11) {
      for (final sql in [
        'ALTER TABLE sales_events ADD COLUMN cash_counted REAL',
        'ALTER TABLE sales ADD COLUMN customer_id INTEGER',
      ]) {
        try {
          await db.execute(sql);
        } catch (_) {}
      }
      await db.execute('''
        CREATE TABLE IF NOT EXISTS customers (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL,
          phone TEXT,
          created_at TEXT NOT NULL
        )
      ''');
    }
    if (oldVersion < 12) {
      try {
        await db.execute('ALTER TABLE sales ADD COLUMN extra_profit REAL NOT NULL DEFAULT 0.0');
      } catch (_) {}
    }

    if (oldVersion < 13) {
      for (final sql in [
        'ALTER TABLE products ADD COLUMN loyalty_goal INTEGER',
        'ALTER TABLE products ADD COLUMN loyalty_reward TEXT',
      ]) {
        try {
          await db.execute(sql);
        } catch (_) {}
      }
      await db.execute('''
        CREATE TABLE IF NOT EXISTS customer_loyalty_redemptions (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          customer_id INTEGER NOT NULL,
          product_id INTEGER NOT NULL,
          units_redeemed INTEGER NOT NULL,
          reward_note TEXT,
          created_at TEXT NOT NULL,
          FOREIGN KEY (customer_id) REFERENCES customers (id) ON DELETE CASCADE,
          FOREIGN KEY (product_id) REFERENCES products (id) ON DELETE CASCADE
        )
      ''');
    }
    if (oldVersion < 14) {
      try {
        await db.execute('ALTER TABLE customer_loyalty_redemptions ADD COLUMN sale_id INTEGER');
      } catch (_) {}
    }
    if (oldVersion < 15) {
      try {
        await db.execute('ALTER TABLE sale_payments ADD COLUMN fee_amount REAL NOT NULL DEFAULT 0.0');
      } catch (_) {}
    }
  }
}
