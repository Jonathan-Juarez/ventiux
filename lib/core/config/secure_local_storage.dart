import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// Almacena el token de sesión de Supabase en Keystore/Keychain en lugar de SharedPreferences
class SecureLocalStorage extends LocalStorage {
  static const _sessionKey = 'ventiux_supabase_session';
  final FlutterSecureStorage _storage;

  const SecureLocalStorage(this._storage);

  @override
  Future<void> initialize() async {}

  @override
  Future<String?> accessToken() => _storage.read(key: _sessionKey);

  @override
  Future<bool> hasAccessToken() async => (await _storage.read(key: _sessionKey)) != null;

  @override
  Future<void> persistSession(String persistSessionString) =>
      _storage.write(key: _sessionKey, value: persistSessionString);

  @override
  Future<void> removePersistedSession() => _storage.delete(key: _sessionKey);
}
