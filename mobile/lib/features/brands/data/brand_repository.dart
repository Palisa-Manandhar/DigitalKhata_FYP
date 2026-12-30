import '../../../core/api/api_client.dart';
import '../models/brand.dart';

class BrandRepository {
  BrandRepository(this.api);
  final ApiClient api;
  Future<BrandPage> list(BrandQuery query) async {
    final path = Uri(
      path: '/brands',
      queryParameters: {
        'search': query.search,
        if (query.category.isNotEmpty) 'categoryId': query.category,
        'status': query.status,
        'page': '${query.page}',
        'pageSize': '30',
      },
    );
    final response = await api.request(path.toString());
    return (
      items: [for (final row in response['items']) Brand.fromJson(row)],
      total: response['total'] as int,
    );
  }

  Future<Brand> detail(String id) async =>
      Brand.fromJson((await api.request('/brands/$id'))['brand']);
  Future<Brand> save(String name, {String? id}) async {
    final response = await api.request(
      id == null ? '/brands' : '/brands/$id',
      method: id == null ? 'POST' : 'PATCH',
      body: {'name': name},
    );
    return Brand.fromJson(response['brand']);
  }

  Future<void> setActive(String id, bool active) async {
    await api.request(
      '/brands/$id/${active ? "activate" : "deactivate"}',
      method: 'PATCH',
    );
  }
}
