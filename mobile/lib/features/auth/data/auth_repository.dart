import '../../../core/api/api_client.dart';
import '../../../core/storage/token_storage.dart';
import '../models/user.dart';

class AuthRepository {
  AuthRepository(this.storage) : api = ApiClient(storage);
  final TokenStorage storage;
  final ApiClient api;
  Future<User?> restore() async {
    if (await storage.read() == null) return null;
    return User.fromJson((await api.request('/auth/me'))['user']);
  }

  Future<User> authenticate(String action, Map<String, String> data) async {
    final result = await api.request('/auth/$action', body: data);
    final user = User.fromJson(result['user']);
    await storage.save(result['token']);
    return user;
  }

  Future<bool> ping(Role role) async {
    final result = await api.request('/${role.name}/ping');
    return result['ok'] == true && result['role'] == role.name.toUpperCase();
  }

  Future<void> logout() => storage.clear();
}
