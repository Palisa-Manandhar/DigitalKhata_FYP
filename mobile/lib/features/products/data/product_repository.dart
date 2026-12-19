import '../../../core/api/api_client.dart';
import '../../../core/api/api_exception.dart';
import '../models/product.dart';

String productError(Object e) => e is ApiException
    ? (e.fields.isEmpty ? e.message : e.fields.values.first)
    : 'Could not load products. Please try again.';

class ProductRepository {
  ProductRepository(this.api);
  final ApiClient api;
  Future<ProductPage> list(
    ProductFilter filter, {
    int page = 1,
    int size = 20,
  }) async {
    final path = Uri(
      path: '/products',
      queryParameters: {...filter.query, 'page': '$page', 'pageSize': '$size'},
    );
    final j = await api.request(path.toString());
    return (
      items: [for (final row in j['items']) Product.fromJson(row)],
      total: j['total'] as int,
    );
  }

  Future<StockSummary> summary() async {
    final j = await api.request('/products/summary');
    return (
      total: j['totalActive'] as int,
      low: j['lowCount'] as int,
      out: j['outCount'] as int,
      value: j['stockValuePaisa'] as int,
    );
  }

  Future<Product> detail(String id) async =>
      Product.fromJson((await api.request('/products/$id'))['product']);
  Future<void> save(Map<String, dynamic> data, String? id) async {
    await api.request(
      id == null ? '/products' : '/products/$id',
      method: id == null ? 'POST' : 'PATCH',
      body: data,
    );
  }

  Future<void> adjust(String id, Map<String, dynamic> data) async {
    await api.request('/products/$id/stock-adjustments', body: data);
  }

  Future<void> action(String id, String action) async {
    await api.request(
      '/products/$id${action == 'delete' ? '' : '/$action'}',
      method: action == 'delete' ? 'DELETE' : 'PATCH',
    );
  }
}
