import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:digital_khata/core/theme/app_colors.dart';

import '../../../core/widgets/app_text_field.dart';
import '../../../core/api/api_exception.dart';
import '../providers/auth_provider.dart';
import 'role_choice_card.dart';

class AuthForm extends ConsumerStatefulWidget {
  const AuthForm({required this.register, super.key});
  final bool register;
  @override
  ConsumerState<AuthForm> createState() => _AuthFormState();
}

class _AuthFormState extends ConsumerState<AuthForm> {
  final form = GlobalKey<FormState>();
  final fields = {
    for (final key in [
      'fullName',
      'phone',
      'password',
      'confirm',
      'email',
      'shopName',
      'shopAddress',
      'shopPhone',
    ])
      key: TextEditingController(),
  };
  bool? owner;
  bool busy = false;
  String? error;
  Map<String, String> errors = {};
  bool get register => widget.register;
  @override
  void dispose() {
    for (final c in fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  String? validate(String key, String raw) {
    final value = raw.trim();
    if (key.startsWith('shop') && owner != true) return null;
    if (value.isEmpty && ['email', 'shopPhone'].contains(key)) return null;
    if (key == 'confirm') {
      return raw == fields['password']!.text ? null : 'Passwords do not match';
    }
    if (key == 'password') {
      return raw.length >= 8 &&
              raw.length <= 64 &&
              RegExp('[a-zA-Z]').hasMatch(raw) &&
              RegExp('[0-9]').hasMatch(raw)
          ? null
          : 'Use 8–64 characters with a letter and a number';
    }
    if (key == 'phone' || key == 'shopPhone') {
      return RegExp(r'^9[78]\d{8}$').hasMatch(value)
          ? null
          : 'Enter 10 digits starting with 97 or 98';
    }
    if (key == 'email') {
      return RegExp(
            r"^(?:[a-z0-9_'+\-]+\.)*[a-z0-9_'+\-]*[a-z0-9_+-]@(?:[a-z0-9][a-z0-9\-]*\.)+[a-z]{2,}$",
          ).hasMatch(value.toLowerCase())
          ? null
          : 'Enter a valid email address';
    }
    final max = key == 'shopAddress' ? 200 : 100;
    return value.length >= 2 && value.length <= max
        ? null
        : 'Enter 2–$max characters';
  }

  Widget field(String key, String label) => AppTextField(
    label,
    key: ValueKey(key),
    controller: fields[key]!,
    validator: (s) => validate(key, s ?? ''),
    error: errors[key],
    onChanged: () {
      if (errors.containsKey(key) || error != null) {
        setState(() {
          errors.remove(key);
          error = null;
        });
      }
    },
    phone: key == 'phone' || key == 'shopPhone',
    secret: key == 'password' || key == 'confirm',
    email: key == 'email',
    hint: register && key == 'password'
        ? 'At least 8 characters, with a letter and a number'
        : null,
  );
  Future<void> submit() async {
    if (busy) return;
    FocusScope.of(context).unfocus();
    final valid = form.currentState!.validate();
    if (register && owner == null) {
      setState(() => error = 'Choose a shopkeeper or customer account');
      return;
    }
    if (!valid) {
      setState(() => error = 'Please check the highlighted fields');
      return;
    }
    final data = <String, String>{
      'phone': fields['phone']!.text,
      'password': fields['password']!.text,
    };
    if (register) {
      data['role'] = owner! ? 'OWNER' : 'CUSTOMER';
      for (final key in [
        'fullName',
        'email',
        if (owner!) ...['shopName', 'shopAddress', 'shopPhone'],
      ]) {
        final value = fields[key]!.text.trim();
        if (value.isNotEmpty) data[key] = value;
      }
    }
    setState(() {
      busy = true;
      error = null;
      errors = {};
    });
    try {
      final controller = ref.read(authProvider.notifier);
      if (register) {
        await controller.register(data);
      } else {
        await controller.login(data);
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          error = e.message;
          errors = {...e.fields};
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => error = 'Could not save your session. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const heading = TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.bold,
      color: navy,
    );
    return Scaffold(
      appBar: AppBar(
        backgroundColor: mint,
        leading: BackButton(
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/welcome');
            }
          },
        ),
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 4, 22, 26),
              child: Form(
                key: form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      register ? 'Create your account' : 'Welcome back',
                      style: heading.copyWith(fontSize: 26),
                    ),
                    if (!register)
                      const Text(
                        'Log in to your khata',
                        style: TextStyle(fontSize: 16, color: slate),
                      ),
                    const SizedBox(height: 24),
                    if (register) ...[
                      const Text('Who are you?', style: heading),
                      for (final choice in [true, false])
                        Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: RoleChoiceCard(
                            owner: choice,
                            selected: owner == choice,
                            onTap: () {
                              if (!busy) {
                                setState(() {
                                  owner = choice;
                                  error = null;
                                  errors = {};
                                });
                              }
                            },
                          ),
                        ),
                      const SizedBox(height: 24),
                      field('fullName', 'Full name'),
                    ],
                    field('phone', 'Phone number'),
                    field('password', 'Password'),
                    if (register) ...[
                      field('confirm', 'Confirm password'),
                      field('email', 'Email (optional)'),
                      AnimatedSize(
                        duration: const Duration(milliseconds: 270),
                        alignment: Alignment.topCenter,
                        child: owner == true
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Your shop', style: heading),
                                  const SizedBox(height: 16),
                                  field('shopName', 'Shop name'),
                                  field('shopAddress', 'Shop address'),
                                  field('shopPhone', 'Shop phone (optional)'),
                                ],
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                    if (error != null)
                      Semantics(
                        liveRegion: true,
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: redChip,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            error!,
                            style: const TextStyle(color: redText),
                          ),
                        ),
                      ),
                    ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 52),
                      child: FilledButton(
                        onPressed: busy ? null : submit,
                        child: busy
                            ? const SizedBox.square(
                                dimension: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  semanticsLabel: 'Signing in',
                                ),
                              )
                            : Text(register ? 'Create account' : 'Log in'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: busy
                          ? null
                          : () => context.replace(
                              register ? '/login' : '/register',
                            ),
                      child: Text(
                        register
                            ? 'Already have an account? Log in'
                            : 'New here? Create account',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: tealDark),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
