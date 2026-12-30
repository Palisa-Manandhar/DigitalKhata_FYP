import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/api/api_client.dart';
import '../auth/providers/auth_provider.dart';
import '../customers/models/customer.dart';
import '../products/models/product_display.dart';

typedef Json = Map<String, dynamic>;
String requestKey() {
  final random = Random.secure();
  return List.generate(
    16,
    (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
}

DateTime nepalTime(DateTime t) => t.toUtc().add(const Duration(minutes: 345));
DateTime shopDay(DateTime t) => DateTime.utc(t.year, t.month, t.day);
String stamp(DateTime time) => DateFormat('d MMM yyyy, h:mm a').format(time);

class Payment {
  Payment(Json j)
    : amount = j['amountPaisa'],
      tendered = j['tenderedPaisa'],
      method = j['method'],
      initial = j['initial'],
      time = nepalTime(DateTime.parse(j['createdAt']));
  final int amount, tendered;
  final String method;
  final bool initial;
  final DateTime time;
}

class Bill {
  Bill(Json j)
    : id = j['id'],
      total = j['totalPaisa'],
      balance = j['balancePaisa'],
      customer = j['customer'] == null
          ? null
          : Customer.fromJson(j['customer']),
      time = nepalTime(DateTime.parse(j['createdAt'])),
      due = j['dueDate'] == null
          ? null
          : DateTime.parse('${j['dueDate']}T00:00:00Z'),
      items = [
        for (final i in j['items'])
          (
            name: productDisplayName(i['productSnapshot']),
            unit: i['productSnapshot']['unit'] as String,
            quantity: i['quantity'] as num,
            price: i['pricePaisa'] as int,
            total: i['lineTotalPaisa'] as int,
          ),
      ],
      payments = [for (final p in j['payments']) Payment(p)];
  final String id;
  final Customer? customer;
  final int total, balance;
  final DateTime time;
  final DateTime? due;
  final List<({String name, String unit, num quantity, int price, int total})>
  items;
  final List<Payment> payments;
  String get name => customer?.fullName ?? 'Walk-in';
  String get mode => due == null
      ? payments.first.method
      : payments.any((p) => p.initial)
      ? 'Partial'
      : 'Credit';
  String get paymentLabel =>
      due != null && balance == 0 ? '$mode · Settled' : mode;
  String status(DateTime today) => balance == 0
      ? 'Settled'
      : due!.isBefore(today)
      ? 'Overdue'
      : 'Upcoming';
}

typedef Book = ({String shop, List<Bill> bills});

class SalesRepository {
  SalesRepository(this.api);
  final ApiClient api;
  Future<Json> performance({String? from, String? to}) {
    return api.request(
      Uri(
        path: '/sales/performance',
        queryParameters: {'from': ?from, 'to': ?to},
      ).toString(),
    );
  }

  Future<Book> load() async {
    final data = await api.request('/sales');
    return (
      shop: data['shop'] as String,
      bills: [for (final j in data['items']) Bill(j)],
    );
  }

  Future<Bill> save(Json data, {String? saleId}) async => Bill(
    (await api.request(
      saleId == null ? '/sales' : '/sales/$saleId/payments',
      body: data,
    ))['sale'],
  );
}

final salesRepositoryProvider = Provider((ref) {
  ref.watch(authProvider.select((a) => a.user?.id));
  return SalesRepository(ref.watch(repositoryProvider).api);
});
final bookProvider = FutureProvider.autoDispose<Book>(
  (ref) => ref.watch(salesRepositoryProvider).load(),
  retry: (n, e) => null,
);

extension Ledger on Iterable<Bill> {
  int get outstanding => fold(0, (v, b) => v + b.balance);
  int get revenue => fold(0, (v, b) => v + b.total);
  Map<String, List<Bill>> get byCustomer {
    final result = <String, List<Bill>>{};
    for (final b in this) {
      if (b.due != null) (result[b.customer!.id] ??= []).add(b);
    }
    return result;
  }
}
