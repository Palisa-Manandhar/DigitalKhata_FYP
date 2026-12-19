import '../../../core/api/api_client.dart';
import '../models/shop_profile.dart';

class ShopRepository {
  ShopRepository(this.api);
  final ApiClient api;
  Future<ShopProfile> load() async =>
      ShopProfile.fromJson((await api.request('/store/profile'))['store']);
  Future<ShopProfile> save(
    Map<String, dynamic> data, {
    required bool setup,
  }) async {
    final response = await api.request(
      setup ? '/store/profile/complete' : '/store/profile',
      method: setup ? 'POST' : 'PUT',
      body: data,
    );
    return ShopProfile.fromJson(response['store']);
  }
}
