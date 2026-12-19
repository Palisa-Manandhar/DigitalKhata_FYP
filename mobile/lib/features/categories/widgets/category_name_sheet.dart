import 'package:material_ui/material_ui.dart';
import 'package:digital_khata/core/theme/app_colors.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:digital_khata/core/api/api_exception.dart';

import '../providers/category_provider.dart';
import '../models/category.dart';

class CategoryNameSheet extends ConsumerStatefulWidget {
  const CategoryNameSheet({super.key, this.category});
  final Category? category;
  @override
  ConsumerState<CategoryNameSheet> createState() => _CategoryNameSheetState();
}

class _CategoryNameSheetState extends ConsumerState<CategoryNameSheet> {
  late final name = TextEditingController(text: widget.category?.name);
  bool busy = false;
  String? error;
  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  Future<void> submit({bool delete = false}) async {
    if (busy) return;
    final value = name.text.trim();
    if (delete) {
      final yes = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Delete category?'),
          content: Text('Remove “${widget.category!.name}” from your shop?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete', style: TextStyle(color: lateRed)),
            ),
          ],
        ),
      );
      if (!mounted || yes != true) return;
    } else if (value.length < 2 || value.length > 40) {
      setState(() => error = 'Use 2–40 characters');
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final repo = ref.read(categoryRepositoryProvider);
      if (delete) {
        await repo.delete(widget.category!.id);
      } else {
        await repo.save(value, id: widget.category?.id);
      }
      if (mounted) {
        Navigator.pop(
          context,
          delete
              ? 'Category deleted'
              : widget.category == null
              ? 'Category added'
              : 'Category renamed',
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(
          () => error = e.status == 409 && delete
              ? 'This category still has products. Move them before deleting it.'
              : e.fields['name'] ?? e.message,
        );
      }
    } catch (_) {
      if (mounted) setState(() => error = 'Unable to save. Please try again.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            children: [
              Text(
                widget.category == null ? 'Add category' : 'Rename category',
                style: const TextStyle(
                  color: navy,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              TextField(
                controller: name,
                autofocus: true,
                enabled: !busy,
                onSubmitted: (_) => submit(),
                decoration: InputDecoration(
                  labelText: 'Category name',
                  border: const OutlineInputBorder(),
                  errorText: error,
                  errorMaxLines: 5,
                ),
              ),
              FilledButton(
                onPressed: busy ? null : () => submit(),
                style: FilledButton.styleFrom(
                  backgroundColor: teal,
                  minimumSize: const Size(0, 50),
                ),
                child: Text(busy ? 'Saving…' : 'Save'),
              ),
              if (widget.category != null)
                TextButton(
                  onPressed: busy ? null : () => submit(delete: true),
                  child: const Text('Delete', style: TextStyle(color: lateRed)),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
