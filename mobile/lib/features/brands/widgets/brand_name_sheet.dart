import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../models/brand.dart';
import '../providers/brand_provider.dart';
import '../../../core/api/api_exception.dart';

Future<Brand?> editBrand(BuildContext context, [Brand? brand]) =>
    showModalBottomSheet<Brand>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: white,
      builder: (_) => BrandNameSheet(brand: brand),
    );

class BrandNameSheet extends ConsumerStatefulWidget {
  const BrandNameSheet({super.key, this.brand});
  final Brand? brand;
  @override
  ConsumerState<BrandNameSheet> createState() => _BrandNameSheetState();
}

class _BrandNameSheetState extends ConsumerState<BrandNameSheet> {
  late final controller = TextEditingController(text: widget.brand?.name);
  bool busy = false;
  String? error;
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (busy) return;
    final name = controller.text.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (name.length < 2 || name.length > 40) {
      setState(() => error = 'Use 2–40 characters');
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final saved = await ref
          .read(brandRepositoryProvider)
          .save(name, id: widget.brand?.id);
      if (!mounted) return;
      refreshBrands(ref);
      Navigator.pop(context, saved);
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = e is ApiException
              ? e.fields['name'] ?? e.message
              : 'Could not save the brand. Try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          20 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [
            Text(
              widget.brand == null ? 'Add brand' : 'Edit brand',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: navy,
              ),
            ),
            TextField(
              key: const ValueKey('brand-name'),
              controller: controller,
              autofocus: true,
              enabled: !busy,
              onSubmitted: (_) => save(),
              decoration: InputDecoration(
                labelText: 'Brand name',
                border: const OutlineInputBorder(),
                errorText: error,
                errorMaxLines: 5,
              ),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: teal,
                minimumSize: const Size(0, 50),
              ),
              onPressed: busy ? null : save,
              child: Text(busy ? 'Saving…' : 'Save'),
            ),
          ],
        ),
      ),
    ),
  );
}
