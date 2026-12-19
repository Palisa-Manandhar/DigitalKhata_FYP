import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/money_format.dart';
import '../../products/models/product.dart';
import '../models/purchase.dart';

// Preview only. The server re-calculates all saved line totals.
int previewPaisa(num quantity, int cost) =>
    ((BigInt.from((quantity * 1000).round()) * BigInt.from(cost) +
                BigInt.from(500)) ~/
            BigInt.from(1000))
        .toInt();

class DraftLine {
  DraftLine(
    this.productId,
    this.name,
    this.unit,
    int price, {
    this.itemId,
    this.ordered,
  }) : quantity = quantityText(ordered ?? 1),
       cost = paisaToRupees(price);
  DraftLine.fromItem(PurchaseItem item)
    : this(
        item.productId,
        item.name,
        item.unit,
        item.cost,
        itemId: item.id,
        ordered: item.ordered,
      );
  final String productId, name, unit;
  final String? itemId;
  final num? ordered;
  String quantity, cost;
  num? get count => quantityInput(quantity, unit);
  int? get price => rupeesToPaisa(cost);
  int get total => previewPaisa(count ?? 0, price ?? 0);
  String? error(bool receiving) {
    if (count == null || (!receiving && count == 0)) {
      return fractional(unit)
          ? 'Check quantity (up to 3 decimals)'
          : 'Use whole units';
    }
    if (receiving && count! > 2 * ordered!) {
      return 'Receive at most twice the order';
    }
    if (price == null || price! > 2147483647) return 'Check cost in rupees';
    return null;
  }

  Map<String, dynamic> json(bool receiving) => {
    if (receiving) ...{
      'itemId': itemId,
      'receivedQuantity': count,
    } else ...{
      'productId': productId,
      'quantity': count,
    },
    'unitCostPaisa': price,
  };
}

class PurchaseDraft {
  PurchaseDraft(Purchase? p)
    : lines = [
        for (final i in p?.items ?? <PurchaseItem>[]) DraftLine.fromItem(i),
      ];
  final List<DraftLine> lines;
  int get total => lines.fold(0, (sum, l) => sum + l.total);
  String? validate({bool receive = false}) {
    if (lines.isEmpty) return 'Add at least one item';
    if (lines.map((l) => l.productId).toSet().length != lines.length) {
      return 'Each product can only appear once';
    }
    for (final line in lines) {
      final issue = line.error(receive);
      if (issue != null) return '${line.name} · $issue';
    }
    return null;
  }
}

final purchaseDraftProvider = Provider.autoDispose
    .family<PurchaseDraft, Purchase?>((ref, p) => PurchaseDraft(p));
