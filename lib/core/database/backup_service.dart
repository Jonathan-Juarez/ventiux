import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import '../result/result.dart';
import 'database_helper.dart';

typedef RestoredBusinessProfile = ({String? businessName, String? businessLogoPath});

// Exporta e importa respaldos ZIP (SQLite + fotos + perfil del negocio) eligiendo ubicación directa
class BackupService {
  static const _dbEntryName = 'food_sales.db';
  static const _imagesPrefix = 'product_images/';
  static const _businessPrefix = 'business/';
  static const _profileEntryName = 'business/profile.json';
  static const _sqliteHeader = 'SQLite format 3\x00';
  static const _requiredTables = {'products', 'sales_events', 'sales', 'sale_items'};

  static Future<Result<Uint8List>> buildBackupBytes({String businessName = '', String businessLogoPath = ''}) async {
    try {
      final dbPath = await DatabaseHelper.instance.databaseFilePath;
      final dbFile = File(dbPath);
      if (!await dbFile.exists()) return const Failure('No se encontró la base de datos local.');

      final archive = Archive();
      final dbBytes = await dbFile.readAsBytes();
      archive.addFile(ArchiveFile(_dbEntryName, dbBytes.length, dbBytes));

      final docsDir = await getApplicationDocumentsDirectory();
      final imagesDir = Directory(p.join(docsDir.path, 'product_images'));
      if (await imagesDir.exists()) {
        // Empaqueta únicamente fotos referenciadas por los productos de la cuenta activa
        final db = await DatabaseHelper.instance.database;
        final imgRows = await db.query('products', columns: ['image_path'], where: "image_path IS NOT NULL AND image_path != ''");
        final activeNames = {
          for (final r in imgRows)
            if ((r['image_path'] as String?)?.isNotEmpty == true) p.basename(r['image_path'] as String),
        };
        for (final fileName in activeNames) {
          final imgFile = File(p.join(imagesDir.path, fileName));
          if (!await imgFile.exists()) continue;
          final bytes = await imgFile.readAsBytes();
          archive.addFile(ArchiveFile('$_imagesPrefix$fileName', bytes.length, bytes));
        }
      }

      if (businessName.trim().isNotEmpty || businessLogoPath.isNotEmpty) {
        final logoFile = businessLogoPath.isNotEmpty ? File(businessLogoPath) : null;
        final hasLogo = logoFile != null && await logoFile.exists();
        final logoFileName = hasLogo ? 'logo${p.extension(logoFile.path).isEmpty ? ".webp" : p.extension(logoFile.path)}' : '';
        if (hasLogo) {
          final logoBytes = await logoFile.readAsBytes();
          archive.addFile(ArchiveFile('$_businessPrefix$logoFileName', logoBytes.length, logoBytes));
        }
        final profileBytes = utf8.encode(jsonEncode({'businessName': businessName.trim(), 'logoFile': logoFileName}));
        archive.addFile(ArchiveFile(_profileEntryName, profileBytes.length, profileBytes));
      }

      final zipBytes = await Isolate.run(() => Uint8List.fromList(ZipEncoder().encode(archive)));
      return Success(zipBytes);
    } catch (_) {
      return const Failure('No se pudo preparar el respaldo.');
    }
  }

  static Future<Result<String?>> exportBackup({String businessName = '', String businessLogoPath = ''}) async {
    try {
      final built = await buildBackupBytes(businessName: businessName, businessLogoPath: businessLogoPath);
      final zipBytes = switch (built) {
        Success(:final data) => data,
        Failure(:final message) => throw Exception(message),
      };
      final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
      final savedUri = await FilePicker.saveFile(
        dialogTitle: 'Guardar respaldo Ventiux',
        fileName: 'ventiux_respaldo_$stamp.zip',
        bytes: zipBytes,
      );
      if (savedUri == null) return const Success(null);

      // En escritorio saveFile puede devolver solo la ruta sin escribir los bytes
      if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
        final target = File.fromUri(savedUri);
        if (!await target.exists() || await target.length() == 0) {
          await target.writeAsBytes(zipBytes, flush: true);
        }
      }
      return Success(savedUri.toString());
    } catch (_) {
      return const Failure('No se pudo guardar el respaldo.');
    }
  }

  static Future<Result<RestoredBusinessProfile?>> importBackup() async {
    try {
      final picked = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['zip']);
      if (picked.isEmpty) return const Success(null);
      final filePath = picked.first.path;
      if (filePath == null) return const Failure('No se pudo leer el archivo seleccionado.');

      final zipBytes = await File(filePath).readAsBytes();
      return await restoreBackupBytes(zipBytes);
    } catch (_) {
      return const Failure('No se pudo restaurar el respaldo. Verifica que el archivo ZIP sea válido.');
    }
  }

  static Future<Result<RestoredBusinessProfile?>> restoreBackupBytes(Uint8List zipBytes) async {
    try {
      final archive = await Isolate.run(() => ZipDecoder().decodeBytes(zipBytes));
      final dbEntry = archive.findFile(_dbEntryName);
      if (dbEntry == null || !dbEntry.isFile) {
        return const Failure('El archivo no contiene un respaldo válido de Ventiux.');
      }

      final dbBytes = dbEntry.readBytes() ?? const <int>[];
      if (dbBytes.length < 16 || latin1.decode(dbBytes.sublist(0, 16)) != _sqliteHeader) {
        return const Failure('El archivo de base de datos está dañado o no es SQLite.');
      }

      // Valida tablas requeridas en un archivo temporal antes de reemplazar la BD activa
      final tempDir = await getTemporaryDirectory();
      final tempDbFile = File(p.join(tempDir.path, 'ventiux_validate_tmp.db'));
      await tempDbFile.writeAsBytes(dbBytes, flush: true);
      final tempDb = await openReadOnlyDatabase(tempDbFile.path);
      final tables = (await tempDb.rawQuery("SELECT name FROM sqlite_master WHERE type='table'"))
          .map((r) => r['name'] as String)
          .toSet();
      await tempDb.close();
      await tempDbFile.delete();

      if (!_requiredTables.every(tables.contains)) {
        return const Failure('El respaldo no corresponde a la estructura de Ventiux.');
      }

      await DatabaseHelper.instance.closeDatabase();
      final liveDbPath = await DatabaseHelper.instance.databaseFilePath;
      await File(liveDbPath).writeAsBytes(dbBytes, flush: true);

      final docsDir = await getApplicationDocumentsDirectory();
      final imagesDir = Directory(p.join(docsDir.path, 'product_images'));
      if (!await imagesDir.exists()) await imagesDir.create(recursive: true);

      for (final file in archive.files) {
        if (!file.isFile || !file.name.startsWith(_imagesPrefix)) continue;
        final safeName = p.basename(file.name);
        if (safeName.isEmpty || safeName == '.' || safeName == '..') continue;
        final bytes = file.readBytes();
        if (bytes == null) continue;
        await File(p.join(imagesDir.path, safeName)).writeAsBytes(bytes, flush: true);
      }

      String? restoredName;
      String? restoredLogoPath;
      final profileEntry = archive.findFile(_profileEntryName);
      if (profileEntry != null && profileEntry.isFile) {
        final profileJson = jsonDecode(utf8.decode(profileEntry.readBytes() ?? const <int>[])) as Map<String, dynamic>;
        restoredName = (profileJson['businessName'] as String?)?.trim();
        final logoName = p.basename((profileJson['logoFile'] as String?) ?? '');
        if (logoName.isNotEmpty && logoName != '.' && logoName != '..') {
          final logoEntry = archive.findFile('$_businessPrefix$logoName');
          if (logoEntry != null && logoEntry.isFile) {
            final bizDir = Directory(p.join(docsDir.path, 'business_profile'));
            if (!await bizDir.exists()) await bizDir.create(recursive: true);
            final targetLogo = p.join(bizDir.path, logoName);
            await File(targetLogo).writeAsBytes(logoEntry.readBytes() ?? const <int>[], flush: true);
            restoredLogoPath = targetLogo;
          }
        }
      }

      final db = await DatabaseHelper.instance.database;
      // Re-enlaza image_path al directorio interno actual para funcionar entre dispositivos distintos
      final rows = await db.query('products', columns: ['id', 'image_path'], where: "image_path IS NOT NULL AND image_path != ''");
      for (final row in rows) {
        final oldPath = row['image_path'] as String?;
        if (oldPath == null || oldPath.isEmpty) continue;
        final newPath = p.join(imagesDir.path, p.basename(oldPath));
        if (newPath != oldPath && await File(newPath).exists()) {
          await db.update('products', {'image_path': newPath}, where: 'id = ?', whereArgs: [row['id']]);
        }
      }
      return Success((businessName: restoredName, businessLogoPath: restoredLogoPath));
    } catch (_) {
      return const Failure('No se pudo restaurar el respaldo. Verifica que el archivo ZIP sea válido.');
    }
  }
}
