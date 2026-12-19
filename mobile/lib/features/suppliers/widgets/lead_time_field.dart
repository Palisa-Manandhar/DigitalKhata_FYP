import 'package:material_ui/material_ui.dart';
import 'package:digital_khata/core/theme/app_colors.dart';

import '../models/supplier.dart';

class LeadTimeField extends StatelessWidget {
  const LeadTimeField(this.days, this.change, {super.key});
  final int days;
  final ValueChanged<int> change;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(
        'Usually delivers in',
        style: TextStyle(color: navy, fontWeight: FontWeight.w600),
      ),
      Row(
        children: [
          IconButton(
            tooltip: 'One day less',
            onPressed: days > 0 ? () => change(days - 1) : null,
            icon: const Icon(Icons.remove),
          ),
          Expanded(
            child: Text(
              delivery(days),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: tealDark,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          IconButton(
            tooltip: 'One day more',
            onPressed: days < 60 ? () => change(days + 1) : null,
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      Wrap(
        children: [
          for (final n in [0, 1, 2, 3, 7])
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: n == days ? tealDark : slate,
                padding: const EdgeInsets.symmetric(horizontal: 7),
                minimumSize: const Size(0, 42),
              ),
              onPressed: () => change(n),
              child: Text(n == 7 ? '1 week' : delivery(n)),
            ),
        ],
      ),
    ],
  );
}
