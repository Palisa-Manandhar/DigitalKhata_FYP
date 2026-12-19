import 'package:material_ui/material_ui.dart';
import 'package:digital_khata/core/theme/app_colors.dart';

import '../models/supplier.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/supplier_list_provider.dart';
import '../providers/supplier_detail_provider.dart';
import '../data/supplier_repository.dart';

import '../widgets/lead_time_field.dart';

class SupplierFormScreen extends ConsumerStatefulWidget {
  const SupplierFormScreen({super.key, this.supplier});
  final Supplier? supplier;
  @override
  ConsumerState<SupplierFormScreen> createState() => _FormState();
}

class _FormState extends ConsumerState<SupplierFormScreen> {
  Supplier? get s => widget.supplier;
  final form = GlobalKey<FormState>();
  late int days = s?.days ?? 2;
  late final values = <String, String?>{
    'name': s?.name,
    'contactPerson': s?.contact,
    'phone': s?.phone,
    'altPhone': s?.alt,
    'address': s?.address,
    'panVatNumber': s?.pan,
    'notes': s?.notes,
  };
  bool dirty = false, busy = false;
  String? error;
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
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    if (mounted && yes == true) Navigator.pop(context);
  }

  Widget field(String key, String label, {int max = 80, bool phone = false}) =>
      TextFormField(
        initialValue: values[key],
        maxLines: key == 'notes' ? 3 : 1,
        maxLength: max,
        keyboardType: phone
            ? TextInputType.phone
            : key == 'panVatNumber'
            ? TextInputType.number
            : TextInputType.text,
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: white,
          border: const OutlineInputBorder(),
          counterText: key == 'notes' ? null : '',
        ),
        onChanged: (v) => setState(() {
          values[key] = v.trim().isEmpty ? null : v.trim();
          dirty = true;
          error = null;
        }),
        validator: (value) {
          final v = value?.trim() ?? '';
          if (key == 'name' && v.length < 2) {
            return 'Enter a name with at least 2 characters';
          }
          if (phone &&
              (key == 'phone' || v.isNotEmpty) &&
              !nepaliPhone.hasMatch(v)) {
            return 'Enter a Nepali mobile or landline number';
          }
          if (key == 'panVatNumber' &&
              v.isNotEmpty &&
              !RegExp(r'^\d{9}$').hasMatch(v)) {
            return 'Enter 9 digits';
          }
          return null;
        },
      );
  Future<void> save() async {
    if (!form.currentState!.validate()) {
      setState(() => error = 'Check the highlighted fields');
      return;
    }
    setState(() => busy = true);
    try {
      await ref.read(supplierRepositoryProvider).save(s?.id, {
        ...values,
        'defaultLeadTimeDays': days,
      });
      if (mounted) {
        refreshSuppliers(ref);
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = supplierError(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !dirty && !busy,
    onPopInvokedWithResult: (done, _) {
      if (!done) discard();
    },
    child: Scaffold(
      backgroundColor: mint,
      appBar: AppBar(title: Text(s == null ? 'Add supplier' : 'Edit supplier')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: form,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 16,
                    children: [
                      field('name', 'Supplier name'),
                      field('contactPerson', 'Contact person (optional)'),
                      field('phone', 'Phone', phone: true, max: 10),
                      field(
                        'altPhone',
                        'Other phone (optional)',
                        phone: true,
                        max: 10,
                      ),
                      LeadTimeField(
                        days,
                        (v) => setState(() {
                          dirty = true;
                          days = v;
                        }),
                      ),
                      field('address', 'Address (optional)', max: 300),
                      field('panVatNumber', 'PAN/VAT (optional)', max: 9),
                      field('notes', 'Notes (optional)', max: 500),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (error != null)
                    Text(error!, style: const TextStyle(color: lateRed)),
                  FilledButton(
                    onPressed: busy ? null : save,
                    style: FilledButton.styleFrom(
                      backgroundColor: teal,
                      minimumSize: const Size(0, 50),
                    ),
                    child: Text(busy ? 'Saving…' : 'Save supplier'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
