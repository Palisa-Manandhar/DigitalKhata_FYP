import 'package:material_ui/material_ui.dart';
import 'package:digital_khata/core/theme/app_colors.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/shop_provider.dart';
import '../widgets/shop_states.dart';

class ShopProfileScreen extends ConsumerWidget {
  const ShopProfileScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(shopProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Shop profile'),
        actions: [
          TextButton(
            onPressed: () => context.push('/shop/edit'),
            child: const Text('Edit', style: TextStyle(color: tealDark)),
          ),
        ],
      ),
      body: SafeArea(
        child: state.when(
          loading: () => const ShopLoading(),
          error: (e, _) => ShopError(e, () => ref.invalidate(shopProvider)),
          data: (s) => ListView(
            children: [
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 6,
                  children: [
                    Text(
                      s.name,
                      style: const TextStyle(
                        color: navy,
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      s.type,
                      style: const TextStyle(
                        color: tealDark,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              for (final row in [
                ('Phone', s.field('phone')),
                ('Email', s.field('email')),
                ('Address', s.address),
                ('PAN', s.field('panNumber')),
                ('Opening hours', s.hours),
              ]) ...[
                ListTile(
                  tileColor: white,
                  title: Text(
                    row.$1,
                    style: const TextStyle(fontSize: 13, color: muted),
                  ),
                  subtitle: Text(
                    row.$2.isEmpty ? 'Not provided' : row.$2,
                    style: const TextStyle(
                      color: navy,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 6,
                  ),
                ),
                const Divider(height: 1, color: divider),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
