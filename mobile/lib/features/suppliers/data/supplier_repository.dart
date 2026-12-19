import '../../../core/api/api_client.dart';
import '../../../core/api/api_exception.dart';
import '../models/supplier.dart';

String supplierError(Object e) => e is ApiException
    ? (e.fields.isEmpty ? e.message : e.fields.values.first)
    : 'Unable to complete this request. Please try again.';

class SupplierRepository {
  SupplierRepository(this.api);
  final ApiClient api;
  Future<SuppliersPage> list(
    String search, {
    String status = 'ACTIVE',
    int page = 1,
  }) async {
    final j = await api.request(
      Uri(
        path: '/suppliers',
        queryParameters: {'search': search, 'status': status, 'page': '$page'},
      ).toString(),
    );
    return (
      items: [for (final row in j['items']) Supplier.fromJson(row)],
      total: j['total'] as int,
    );
  }

  Future<Supplier> detail(String id) async =>
      Supplier.fromJson((await api.request('/suppliers/$id'))['supplier']);
  Future<List<SupplierProduct>> forProduct(String id) async => [
    for (final row in (await api.request(
      '/products/$id/suppliers',
    ))['suppliers'])
      SupplierProduct.fromJson(row),
  ];
  Future<void> save(String? id, Map<String, dynamic> data) async {
    await api.request(
      id == null ? '/suppliers' : '/suppliers/$id',
      method: id == null ? 'POST' : 'PATCH',
      body: data,
    );
  }

  Future<void> action(String id, String key) async {
    await api.request(
      '/suppliers/$id${key == 'delete' ? '' : '/$key'}',
      method: key == 'delete' ? 'DELETE' : 'PATCH',
    );
  }

  Future<void> link(
    String id,
    String product,
    Map<String, dynamic>? data, {
    required bool edit,
  }) async {
    await api.request(
      '/suppliers/$id/products${edit ? '/$product' : ''}',
      method: data == null
          ? 'DELETE'
          : edit
          ? 'PATCH'
          : 'POST',
      body: data == null ? null : {if (!edit) 'productId': product, ...data},
    );
  }
}
