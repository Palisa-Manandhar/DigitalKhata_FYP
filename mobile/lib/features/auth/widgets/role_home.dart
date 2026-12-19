import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:digital_khata/core/theme/app_colors.dart';

import '../../../core/widgets/app_logo.dart';
import '../../../core/widgets/app_button.dart';
import '../providers/auth_provider.dart';
import '../models/user.dart';

class RoleHome extends ConsumerStatefulWidget {
  const RoleHome(this.role, {super.key, this.menu});
  final Role role;
  final Widget? menu;
  @override
  ConsumerState<RoleHome> createState() => _RoleHomeState();
}

class _RoleHomeState extends ConsumerState<RoleHome> {
  late final Future<bool> check = ref
      .read(authProvider.notifier)
      .ping(widget.role);
  Future<void> confirm() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('You will need to log in again.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (!mounted || yes != true) return;
    try {
      await ref.read(authProvider.notifier).logout();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not log out. Please try again.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user;
    if (user == null || user.role != widget.role) {
      return const SizedBox.shrink();
    }
    final serverCheck = FutureBuilder<bool>(
      future: check,
      builder: (context, snapshot) => Text(
        snapshot.connectionState != ConnectionState.done
            ? 'Checking server…'
            : snapshot.data == true
            ? 'Server check: OK'
            : 'Server check: unavailable',
        style: TextStyle(
          color: snapshot.data == true ? greenText : slate,
          fontSize: 13,
        ),
      ),
    );
    return Scaffold(
      appBar: AppBar(title: const AppLogo(), automaticallyImplyLeading: false),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(22),
          children: [
            if (widget.menu != null) ...[
              widget.menu!,
              const SizedBox(height: 16),
              serverCheck,
            ] else
              Card(
                color: white,
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 12,
                    children: [
                      Text(
                        'Welcome, ${user.fullName}',
                        style: const TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.bold,
                          color: navy,
                        ),
                      ),
                      Text(
                        user.role.label,
                        style: const TextStyle(
                          color: tealDark,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text('+977 ${user.phone}'),
                      const Divider(),
                      Text(switch (user.role) {
                        Role.owner => '${user.shopName}\n${user.shopAddress}',
                        Role.customer => 'Connected shops will appear here.',
                        Role.admin =>
                          'Admin panel: account management coming soon.',
                      }),
                      serverCheck,
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 24),
            AppButton('Log out', confirm, outlined: true),
          ],
        ),
      ),
    );
  }
}
