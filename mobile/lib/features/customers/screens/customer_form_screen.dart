import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../shop/widgets/shop_states.dart';
import '../models/customer.dart';
import '../models/customer_input.dart';
import '../providers/customer_provider.dart';

class CustomerFormScreen extends ConsumerWidget {
  const CustomerFormScreen({super.key, this.id});
  final String? id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (id == null) return const _CustomerForm();
    final data = ref.watch(customerDetailProvider(id!));
    return data.when(
      loading: () => Scaffold(
        appBar: AppBar(title: const Text('Edit customer')),
        body: const ShopLoading(),
      ),
      error: (error, _) => Scaffold(
        appBar: AppBar(title: const Text('Edit customer')),
        body: ShopError(
          error,
          () => ref.invalidate(customerDetailProvider(id!)),
        ),
      ),
      data: (customer) =>
          _CustomerForm(key: ValueKey(customer.id), customer: customer),
    );
  }
}

class _CustomerForm extends ConsumerStatefulWidget {
  const _CustomerForm({this.customer, super.key});
  final Customer? customer;
  @override
  ConsumerState<_CustomerForm> createState() => _FormState();
}

class _FormState extends ConsumerState<_CustomerForm> {
  final form = GlobalKey<FormState>();
  final scroll = ScrollController();
  Customer? get customer => widget.customer;
  late final values = <String, String>{
    'fullName': customer?.fullName ?? '',
    'phone': customer?.phone ?? '',
    'address': customer?.address ?? '',
    'email': customer?.email ?? '',
    'notes': customer?.notes ?? '',
  };
  final serverErrors = <String, String>{};
  String? error;
  bool busy = false, dirty = false;
  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  Future<void> discard() async {
    if (busy) return;
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Discard unsaved changes?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep editing'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    if (mounted && yes == true) context.pop();
  }

  Future<void> save() async {
    if (busy) return;
    FocusScope.of(context).unfocus();
    if (!form.currentState!.validate()) {
      setState(() => error = 'Check the highlighted fields');
      scroll.jumpTo(0);
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final fields = <String, String?>{};
      for (final entry in values.entries) {
        final v = entry.value.trim();
        fields[entry.key] = v.isEmpty ? null : v;
      }
      fields['fullName'] = cleanName(values['fullName']!);
      fields['phone'] = mobileDigits(values['phone']!);
      final saved = await ref
          .read(customerRepositoryProvider)
          .save(fields, id: customer?.id);
      if (!mounted) return;
      ref.invalidate(customerListProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            customer == null ? 'Customer saved' : 'Customer updated',
          ),
        ),
      );
      if (GoRouterState.of(context).extra == 'checkout') {
        context.pop(saved);
      } else {
        context.pop(true);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        busy = false;
        if (e is ApiException) {
          serverErrors.addAll(e.fields);
          error = serverErrors.keys.any(values.containsKey) ? null : e.message;
        } else {
          error = 'Unable to save this customer. Please try again.';
        }
      });
      form.currentState!.validate();
      scroll.jumpTo(0);
    }
  }

  Widget field(
    String key,
    String title,
    TextInputType keyboard, {
    int lines = 1,
  }) => TextFormField(
    key: ValueKey(key),
    initialValue: values[key],
    enabled: !busy,
    keyboardType: keyboard,
    minLines: lines,
    maxLines: lines,
    textInputAction: lines > 1 ? TextInputAction.newline : TextInputAction.next,
    textCapitalization: key == 'fullName'
        ? TextCapitalization.words
        : TextCapitalization.none,
    decoration: InputDecoration(
      labelText: title,
      border: const OutlineInputBorder(),
      filled: true,
      fillColor: white,
      hintText: key == 'phone' ? '+977 98XXXXXXXX' : null,
      errorMaxLines: 4,
    ),
    onChanged: (v) {
      values[key] = v;
      dirty = true;
      if (serverErrors.containsKey(key) || error != null) {
        setState(() {
          serverErrors.remove(key);
          error = null;
        });
      }
    },
    autovalidateMode: AutovalidateMode.onUserInteraction,
    validator: (v) => validateContact(key, v ?? '') ?? serverErrors[key],
  );

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !dirty && !busy,
    onPopInvokedWithResult: (done, _) {
      if (!done) discard();
    },
    child: Scaffold(
      backgroundColor: mint,
      appBar: AppBar(
        title: Text(customer == null ? 'Add customer' : 'Edit customer'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                controller: scroll,
                padding: const EdgeInsets.all(18),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                child: Form(
                  key: form,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 16,
                    children: [
                      field('fullName', 'Full name', TextInputType.name),
                      field('phone', 'Phone number', TextInputType.phone),
                      field(
                        'address',
                        'Address (optional)',
                        TextInputType.streetAddress,
                        lines: 2,
                      ),
                      field(
                        'email',
                        'Email (optional)',
                        TextInputType.emailAddress,
                      ),
                      field(
                        'notes',
                        'Private notes (optional)',
                        TextInputType.multiline,
                        lines: 3,
                      ),
                      if (error != null)
                        Text(error!, style: const TextStyle(color: lateRed)),
                    ],
                  ),
                ),
              ),
            ),
            if (busy) const LinearProgressIndicator(color: teal),
            ShopButton(
              busy
                  ? 'Saving…'
                  : customer == null
                  ? 'Save customer'
                  : 'Save changes',
              busy ? null : save,
            ),
          ],
        ),
      ),
    ),
  );
}
