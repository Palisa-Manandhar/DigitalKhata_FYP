import '../../../core/api/api_client.dart';
import '../models/category.dart';

abstract interface class CategoryRepository {
  Future<List<Category>> list();
  Future<void> save(String name, {String? id});
  Future<void> delete(String id);
  Future<void> defaults();
}

class ApiCategoryRepository implements CategoryRepository {
  ApiCategoryRepository(this.api);
  final ApiClient api;
  @override
  Future<List<Category>> list() async {
    final result = await api.request('/categories');
    return [for (final row in result['categories']) Category.fromJson(row)];
  }

  @override
  Future<void> save(String name, {String? id}) async {
    await api.request(
      id == null ? '/categories' : '/categories/$id',
      body: {'name': name},
      method: id == null ? 'POST' : 'PATCH',
    );
  }

  @override
  Future<void> delete(String id) async {
    await api.request('/categories/$id', method: 'DELETE');
  }

  @override
  Future<void> defaults() async {
    await api.request('/categories/defaults', body: {});
  }
}
