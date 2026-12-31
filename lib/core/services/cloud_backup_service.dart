import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../database/backup_service.dart';
import '../result/result.dart';

// Sincroniza respaldos ZIP privados en Supabase Storage (1 archivo por cuenta, máx. 1 subida cada 24 h)
class CloudBackupService {
  static const _bucket = 'backups';
  static const _maxBytes = 25 * 1024 * 1024;

  static bool get isConfigured => Supabase.instance.client.auth.currentUser != null;

  static String? _objectPath() {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    return userId == null ? null : '$userId/backup.zip';
  }

  static Future<Result<DateTime>> uploadBackup({String businessName = '', String businessLogoPath = ''}) async {
    final path = _objectPath();
    if (path == null) return const Failure('Inicia sesión para respaldar en la nube.');

    final built = await BackupService.buildBackupBytes(
      businessName: businessName,
      businessLogoPath: businessLogoPath,
    );
    if (built is Failure<Uint8List>) return Failure(built.message);
    final zipBytes = (built as Success<Uint8List>).data;
    if (zipBytes.length > _maxBytes) {
      return const Failure('El respaldo supera el límite permitido de 25 MB.');
    }

    try {
      await Supabase.instance.client.storage.from(_bucket).uploadBinary(
            path,
            zipBytes,
            fileOptions: const FileOptions(
              contentType: 'application/zip',
              upsert: true,
            ),
          );
      return Success(DateTime.now());
    } on StorageException catch (e) {
      final msg = e.message.toLowerCase();
      if (msg.contains('row-level security') || e.statusCode == '403') {
        return const Failure('Ya hiciste un respaldo en las últimas 24 horas.');
      }
      return const Failure('No se pudo subir el respaldo a la nube.');
    } catch (_) {
      return const Failure('Sin conexión para subir el respaldo a la nube.');
    }
  }

  static Future<Result<RestoredBusinessProfile?>> restoreFromCloud() async {
    final path = _objectPath();
    if (path == null) return const Failure('Inicia sesión para restaurar desde la nube.');

    try {
      final bytes = await Supabase.instance.client.storage.from(_bucket).download(path);
      return await BackupService.restoreBackupBytes(bytes);
    } on StorageException catch (e) {
      if (e.statusCode == '404' || e.message.toLowerCase().contains('not found')) {
        return const Failure('Aún no tienes una copia guardada en la nube.');
      }
      return const Failure('No se pudo descargar el respaldo de la nube.');
    } catch (_) {
      return const Failure('Sin conexión para descargar el respaldo de la nube.');
    }
  }
}
