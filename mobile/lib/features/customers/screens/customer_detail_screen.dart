import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../shop/widgets/shop_states.dart';
import '../models/customer.dart';
import '../providers/customer_provider.dart';

import '../../shopkeeper/widgets/initials_avatar.dart';
import 'customers_screen.dart';

class CustomerDetailScreen extends ConsumerStatefulWidget {
  const CustomerDetailScreen(this.id, {super.key});
  final String id;
  @override
  ConsumerState<CustomerDetailScreen> createState() => _CustomerDetailState();
}

class _CustomerDetailState extends ConsumerState<CustomerDetailScreen> {
  bool busy = false;
  final scroll = ScrollController();
  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  Future<void> dial(String phone) async {
    try {
      if (await launchUrl(
        Uri(scheme: 'tel', path: phone),
        mode: LaunchMode.externalApplication,
      )) {
        return;
      }
    } catch (_) {
      /* The shopkeeper can still copy the number. */
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not open the dialer. Copy the number to call.'),
        ),
      );
    }
  }

  Future<void> changeStatus(Customer customer) async {
    if (busy) return;
    final archive = customer.active;
    final action = archive ? 'Archive' : 'Restore';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('$action ${customer.fullName}?'),
        content: Text(
          archive
              ? 'Their details will be kept in Archived. You can restore them at any time.'
              : 'This customer will appear in the active list again.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(action),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true || busy) return;
    setState(() => busy = true);
    try {
      await ref
          .read(customerRepositoryProvider)
          .setArchived(widget.id, archive);
      if (!mounted) return;
      refreshCustomers(ref, widget.id);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(archive ? 'Customer archived' : 'Customer restored'),
        ),
      );
      context.pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e is ApiException
                  ? e.message
                  : 'Could not update the customer. Try again.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final result = ref.watch(customerDetailProvider(widget.id));
    return PopScope(
      canPop: !busy,
      child: Scaffold(
        appBar: AppBar(title: const Text('Customer details')),
        body: SafeArea(
          child: result.when(
            loading: () => const ShopLoading(),
            error: (e, _) => ShopError(
              e,
              () => ref.invalidate(customerDetailProvider(widget.id)),
            ),
            data: (c) => ListView(
              controller: scroll,
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 90),
              children: [
                Row(
                  spacing: 14,
                  children: [
                    InitialsAvatar(c.fullName),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 6,
                        children: [
                          Text(
                            c.fullName,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: navy,
                              fontSize: 22,
                            ),
                          ),
                          Text(
                            c.active ? 'Active' : 'Archived',
                            style: TextStyle(
                              color: c.active ? tealDark : muted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Material(
                  color: white,
                  borderRadius: BorderRadius.circular(12),
                  child: Column(
                    children: [
                      ListTile(
                        title: const Text('Phone number'),
                        subtitle: SelectableText(c.phone),
                        trailing: IconButton.filled(
                          tooltip: 'Call customer',
                          onPressed: () => dial(c.phone),
                          icon: const Icon(Icons.call_outlined),
                          style: IconButton.styleFrom(
                            backgroundColor: mintDeep,
                            foregroundColor: tealDark,
                          ),
                        ),
                      ),
                      for (final entry in {
                        'Address': c.address,
                        'Email': c.email,
                        'Notes (private)': c.notes,
                        'Customer since': DateFormat('d MMM yyyy')
                            .format(c.createdAt!),
                      }.entries) ...[
                        const Divider(height: 1, color: divider),
                        ListTile(
                          title: Text(entry.key),
                          subtitle: SelectableText(
                            entry.value ?? 'Not provided',
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 52),
                    backgroundColor: teal,
                  ),
                  onPressed: busy
                      ? null
                      : () async {
                          final edited = await context.push<bool>(
                            '${CustomersScreen.path}/${c.id}/edit',
                          );
                          if (mounted && edited == true) {
                            if (scroll.hasClients) scroll.jumpTo(0);
                            ref.invalidate(customerDetailProvider(c.id));
                          }
                        },
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Edit customer'),
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: busy ? null : () => changeStatus(c),
                  icon: Icon(
                    c.active
                        ? Icons.archive_outlined
                        : Icons.unarchive_outlined,
                  ),
                  label: Text(
                    busy
                        ? 'Saving…'
                        : c.active
                        ? 'Archive customer'
                        : 'Restore customer',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
