import 'package:material_ui/material_ui.dart';
import 'package:digital_khata/core/theme/app_colors.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:digital_khata/core/api/api_exception.dart';

import '../../auth/providers/auth_provider.dart';
import '../../categories/providers/category_provider.dart';
import '../models/shop_profile.dart';
import '../providers/shop_provider.dart';
import 'shop_states.dart';

class ShopForm extends ConsumerWidget {
  const ShopForm({required this.setup, super.key});
  final bool setup;
  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(shopProvider)
      .when(
        loading: () => const Scaffold(body: SafeArea(child: ShopLoading())),
        error: (e, _) => Scaffold(
          appBar: AppBar(),
          body: SafeArea(
            child: ShopError(e, () => ref.invalidate(shopProvider)),
          ),
        ),
        data: (shop) => _Editor(shop, setup),
      );
}

class _Editor extends ConsumerStatefulWidget {
  const _Editor(this.shop, this.setup);
  final ShopProfile shop;
  final bool setup;
  @override
  ConsumerState<_Editor> createState() => _EditorState();
}

class _EditorState extends ConsumerState<_Editor> {
  final form = GlobalKey<FormState>();
  static const keys = [
    'name',
    'phone',
    'email',
    'district',
    'municipality',
    'wardNo',
    'streetAddress',
    'panNumber',
    'openingTime',
    'closingTime',
  ];
  late final fields = {
    for (final k in keys) k: TextEditingController(text: widget.shop.field(k)),
  };
  late String type = widget.shop.field('shopType');
  bool defaults = true, busy = false, dirty = false, leaving = false;
  String? message;
  Map<String, String> errors = {};
  String value(String k) => fields[k]!.text.trim();
  @override
  void initState() {
    super.initState();
    if (widget.setup && value('phone').isEmpty) {
      fields['phone']!.text = ref.read(authProvider).user?.phone ?? '';
    }
  }

  @override
  void dispose() {
    for (final f in fields.values) {
      f.dispose();
    }
    super.dispose();
  }

  void changed(String k) => setState(() {
    dirty = true;
    errors.remove(k);
    message = null;
    if (k == 'openingTime') errors.remove('closingTime');
  });
  Future<void> back() async {
    if (busy || leaving) return;
    final discard = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Discard changes?'),
        content: const Text('Your changes have not been saved.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep editing'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Discard', style: TextStyle(color: lateRed)),
          ),
        ],
      ),
    );
    if (discard == true && mounted) leave();
  }

  void leave() {
    setState(() => leaving = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        if (context.canPop()) {
          context.pop();
        } else {
          context.go('/shopkeeper/more');
        }
      }
    });
  }

  String? validate(String k) {
    final v = value(k);
    if (v.isEmpty &&
        [
          'name',
          'phone',
          'district',
          'municipality',
          'streetAddress',
        ].contains(k)) {
      return 'Required';
    }
    if (v.isEmpty) return null;
    if (k == 'name' && (v.length < 2 || v.length > 100)) {
      return 'Use 2–100 characters';
    }
    if (k == 'phone' && !RegExp(r'^(9[78]\d{8}|0\d{8,9})$').hasMatch(v)) {
      return 'Enter a Nepali mobile or landline number';
    }
    if (k == 'email' && !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v)) {
      return 'Enter a valid email';
    }
    if (k == 'wardNo' &&
        (!RegExp(r'^\d{1,2}$').hasMatch(v) ||
            int.parse(v) < 1 ||
            int.parse(v) > 35)) {
      return 'Enter a ward from 1 to 35';
    }
    if (k == 'panNumber' && !RegExp(r'^\d{9}$').hasMatch(v)) {
      return 'Enter exactly 9 digits';
    }
    if (k == 'closingTime' && value('openingTime').compareTo(v) >= 0) {
      return 'Choose a time after opening';
    }
    if (v.length > 200 && ['municipality', 'streetAddress'].contains(k)) {
      return 'Use at most 200 characters';
    }
    return null;
  }

  Future<void> save() async {
    if (busy) return;
    FocusScope.of(context).unfocus();
    if (!form.currentState!.validate()) {
      setState(() => message = 'Please check the highlighted fields.');
      return;
    }
    setState(() {
      busy = true;
      message = null;
    });
    try {
      final data = <String, dynamic>{
        for (final k in keys) k: value(k).isEmpty ? null : value(k),
        'shopType': type,
      };
      data['wardNo'] = int.tryParse(value('wardNo'));
      final saved = await ref
          .read(shopRepositoryProvider)
          .save(data, setup: widget.setup);
      if (!mounted) return;
      var notice = 'Shop profile saved';
      if (widget.setup && defaults) {
        try {
          await ref.read(categoryRepositoryProvider).defaults();
        } catch (_) {
          notice =
              'Shop saved. Add common categories later from More → Categories.';
        }
      }
      if (!mounted) return;
      ref.read(authProvider.notifier).updateStore(saved.values);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(notice)));
      if (widget.setup) {
        context.go('/shopkeeper');
      } else {
        leave();
      }
      ref.invalidate(shopProvider);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          errors = {...e.fields};
          message = e.message;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => message = 'Unable to save your shop. Try again.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> pick(String k) async {
    String? selected;
    if (k == 'district') {
      selected = await showDialog<String>(
        context: context,
        builder: (_) => const _DistrictSearch(),
      );
    } else {
      final parts = value(k).split(':');
      final time = await showTimePicker(
        context: context,
        initialTime: parts.length == 2
            ? TimeOfDay(
                hour: int.parse(parts.first),
                minute: int.parse(parts.last),
              )
            : TimeOfDay(hour: k == 'openingTime' ? 8 : 18, minute: 0),
      );
      if (time != null) {
        selected =
            '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
      }
    }
    if (mounted && selected != null) {
      fields[k]!.text = selected;
      changed(k);
    }
  }

  Widget field(String k, String label, {TextInputType? keyboard}) {
    final time = k.endsWith('Time');
    final picker = time || k == 'district';
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        key: ValueKey(k),
        controller: fields[k],
        readOnly: picker,
        keyboardType: keyboard,
        enabled: !busy,
        validator: (_) => validate(k),
        forceErrorText: errors[k],
        onChanged: (_) => changed(k),
        onTap: picker ? () => pick(k) : null,
        decoration: InputDecoration(
          labelText: label,
          errorMaxLines: 4,
          filled: true,
          fillColor: white,
          suffixIcon: picker
              ? (time && value(k).isNotEmpty
                    ? IconButton(
                        tooltip: 'Clear $label',
                        onPressed: () {
                          fields[k]!.clear();
                          changed(k);
                        },
                        icon: const Icon(Icons.close),
                      )
                    : Icon(
                        time ? Icons.schedule : Icons.expand_more,
                        color: tealDark,
                      ))
              : null,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: divider),
          ),
        ),
      ),
    );
  }

  Widget heading(String title) => Padding(
    padding: const EdgeInsets.only(top: 14, bottom: 14),
    child: Text(
      title,
      style: const TextStyle(
        fontWeight: FontWeight.bold,
        fontSize: 18,
        color: navy,
      ),
    ),
  );
  @override
  Widget build(BuildContext context) {
    const icons = [
      Icons.storefront,
      Icons.store,
      Icons.shopping_basket_outlined,
      Icons.edit_outlined,
      Icons.spa_outlined,
      Icons.handyman_outlined,
      Icons.more_horiz,
    ];
    return PopScope(
      canPop: leaving || (!busy && (widget.setup || !dirty)),
      onPopInvokedWithResult: (popped, result) {
        if (!popped && !widget.setup) back();
      },
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: mint,
          title: Text(
            widget.setup ? 'Set up your shop' : 'Edit shop profile',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: navy,
              fontSize: 20,
            ),
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: Form(
                  key: form,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (widget.setup)
                          const Text(
                            'This helps customers recognise your shop. You can change it later.',
                            style: TextStyle(color: muted, height: 1.5),
                          ),
                        heading('Shop'),
                        field('name', 'Shop name'),
                        const Text(
                          'Shop type',
                          style: TextStyle(
                            color: navy,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            for (final (i, entry) in shopTypes.entries.indexed)
                              ChoiceChip(
                                showCheckmark: false,
                                selected: type == entry.key,
                                selectedColor: mintDeep,
                                backgroundColor: white,
                                side: BorderSide(
                                  color: type == entry.key ? teal : divider,
                                ),
                                avatar: Icon(
                                  icons[i],
                                  size: 20,
                                  color: tealDark,
                                ),
                                label: Text(entry.value),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                  horizontal: 8,
                                ),
                                onSelected: busy
                                    ? null
                                    : (_) {
                                        type = entry.key;
                                        changed('shopType');
                                      },
                              ),
                          ],
                        ),
                        if (errors['shopType'] != null)
                          Text(
                            errors['shopType']!,
                            style: const TextStyle(color: lateRed),
                          ),
                        heading('Contact'),
                        field('phone', 'Phone', keyboard: TextInputType.phone),
                        field(
                          'email',
                          'Email (optional)',
                          keyboard: TextInputType.emailAddress,
                        ),
                        heading('Location'),
                        field('district', 'District'),
                        field('municipality', 'Municipality'),
                        field(
                          'wardNo',
                          'Ward number (optional)',
                          keyboard: TextInputType.number,
                        ),
                        field('streetAddress', 'Street / tole'),
                        heading('More details'),
                        field(
                          'panNumber',
                          'PAN (optional)',
                          keyboard: TextInputType.number,
                        ),
                        field('openingTime', 'Opening time (optional)'),
                        field('closingTime', 'Closing time (optional)'),
                        if (widget.setup)
                          CheckboxListTile(
                            value: defaults,
                            onChanged: busy
                                ? null
                                : (v) => setState(() => defaults = v ?? false),
                            controlAffinity: ListTileControlAffinity.leading,
                            contentPadding: EdgeInsets.zero,
                            activeColor: teal,
                            title: const Text(
                              'Add common kirana categories for me',
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              if (message != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Text(
                    message!,
                    style: const TextStyle(color: lateRed),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ShopButton(
                busy
                    ? 'Saving…'
                    : widget.setup
                    ? 'Save and continue'
                    : 'Save changes',
                busy ? null : save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DistrictSearch extends StatefulWidget {
  const _DistrictSearch();
  @override
  State<_DistrictSearch> createState() => _DistrictSearchState();
}

class _DistrictSearchState extends State<_DistrictSearch> {
  String search = '';
  @override
  Widget build(BuildContext context) {
    final options = districts
        .where((name) => name.toLowerCase().contains(search))
        .toList();
    return Dialog(
      backgroundColor: white,
      insetPadding: const EdgeInsets.all(20),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              autofocus: true,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Search districts',
              ),
              onChanged: (v) => setState(() => search = v.trim().toLowerCase()),
            ),
            Flexible(
              child: options.isEmpty
                  ? const Text('No districts found')
                  : ListView.builder(
                      shrinkWrap: true,
                      itemCount: options.length,
                      itemBuilder: (ctx, i) => ListTile(
                        title: Text(options[i]),
                        onTap: () => Navigator.pop(context, options[i]),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
