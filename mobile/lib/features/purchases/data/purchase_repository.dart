import '../../products/models/product_display.dart';
import '../../../core/api/api_client.dart';
import '../../../core/api/api_exception.dart';
import '../models/purchase.dart';

String purchaseError(Object e) => e is ApiException
    ? (e.fields.isEmpty ? e.message : e.fields.values.first)
    : 'Could not complete this request. Please try again.';
typedef PurchaseQuery = ({String status, String supplier, int page});

class PurchaseRepository {
  PurchaseRepository(this.api);
  final ApiClient api;
  Future<PurchasePage> list(PurchaseQuery q) async {
    final data = await api.request(
      Uri(
        path: '/purchases',
        queryParameters: {
          if (q.status != '') 'status': q.status,
          if (q.supplier != '') 'supplierId': q.supplier,
          'page': '${q.page}',
        },
      ).toString(),
    );
    return (
      items: [for (final j in data['items']) Purchase.fromJson(j)],
      total: data['total'] as int,
    );
  }

  Future<Purchase> detail(String id) async =>
      Purchase.fromJson((await api.request('/purchases/$id'))['purchase']);
  Future<Purchase> save(Map<String, dynamic> data, String? id) async =>
      Purchase.fromJson(
        (await api.request(
          id == null ? '/purchases' : '/purchases/$id',
          body: data,
          method: id == null ? 'POST' : 'PATCH',
        ))['purchase'],
      );
  Future<void> action(
    String id,
    String action, {
    Map<String, dynamic>? body,
  }) async {
    await api.request(
      '/purchases/$id${action == 'delete' ? '' : '/$action'}',
      method: action == 'delete' ? 'DELETE' : 'POST',
      body: body,
    );
  }

  Future<({List<Purchase> drafts, List<String> missing})> fromLow(
    List<String> ids,
  ) async {
    final j = await api.request(
      '/purchases/from-low-stock',
      body: {'productIds': ids},
    );
    return (
      drafts: [for (final p in j['purchases']) Purchase.fromJson(p)],
      missing: [for (final p in j['needsSupplier']) productDisplayName(p)],
    );
  }
}
