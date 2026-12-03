import 'package:core/core.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Lembrete do aparelho no Android/iOS (005 R1): Keystore/Keychain pelo `flutter_secure_storage`.
/// Na web o app usa o [CookieVault] (cookie `HttpOnly`, nada legível por script).
class SecureStorageVault implements RememberVault {
  SecureStorageVault([FlutterSecureStorage? storage]) : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;
  static const _key = 'coffee.remember';

  @override
  bool get storesToken => true;

  @override
  Future<String?> read() => _storage.read(key: _key);

  @override
  Future<void> write(String token) => _storage.write(key: _key, value: token);

  @override
  Future<void> clear() => _storage.delete(key: _key);
}
