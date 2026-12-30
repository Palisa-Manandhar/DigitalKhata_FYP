import '../../../core/api/api_client.dart';
import '../models/customer.dart';

class CustomerRepository {
  CustomerRepository(this.api);
  final ApiClient api;

  Future<CustomerPage> list(CustomerQuery query) async {
    final uri = Uri(
      path: '/customers',
      queryParameters: {
        'search': query.search,
        'status': query.status,
        'page': '${query.page}',
      },
    );
    final data = await api.request(uri.toString());
    return (
      items: [for (final row in data['items']) Customer.fromJson(row)],
      total: data['total'] as int,
      activeCount: data['activeCount'] as int,
    );
  }

  Future<Customer> detail(String id) async =>
      Customer.fromJson((await api.request('/customers/$id'))['customer']);

  Future<Customer> save(Map<String, String?> fields, {String? id}) async {
    final result = await api.request(
      id == null ? '/customers' : '/customers/$id',
      method: id == null ? 'POST' : 'PATCH',
      body: fields,
    );
    return Customer.fromJson(result['customer']);
  }

  Future<void> setArchived(String id, bool archive) async {
    await api.request(
      '/customers/$id/${archive ? "archive" : "restore"}',
      method: 'PATCH',
    );
  }
}
