import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class TokenStorage {
  const TokenStorage();
  static const storage = FlutterSecureStorage();
  Future<String?> read() => storage.read(key: 'authToken');
  Future<void> save(String token) =>
      storage.write(key: 'authToken', value: token);
  Future<void> clear() => storage.delete(key: 'authToken');
}
