import 'package:material_ui/material_ui.dart';
import 'package:digital_khata/core/theme/app_colors.dart';
import 'package:flutter/services.dart';

class AppTextField extends StatefulWidget {
  const AppTextField(
    this.label, {
    super.key,
    required this.controller,
    required this.validator,
    this.error,
    this.onChanged,
    this.hint,
    this.phone = false,
    this.secret = false,
    this.email = false,
  });
  final String label;
  final String? error, hint;
  final TextEditingController controller;
  final FormFieldValidator<String> validator;
  final VoidCallback? onChanged;
  final bool phone, secret, email;
  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  bool hidden = true;
  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: lightGrey),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: widget.controller,
        validator: widget.validator,
        forceErrorText: widget.error,
        onChanged: (_) => widget.onChanged?.call(),
        keyboardType: widget.phone
            ? TextInputType.number
            : widget.email
            ? TextInputType.emailAddress
            : TextInputType.text,
        inputFormatters: widget.phone
            ? [
                // Remove a pasted country code before applying the local limit.
                TextInputFormatter.withFunction((oldValue, value) {
                  final local = value.text.trimLeft().replaceFirst(
                    RegExp(r'^\+977'),
                    '',
                  );
                  final digits = local.replaceAll(RegExp(r'\D'), '');
                  if (digits.length > 10) return oldValue;
                  if (digits == value.text) return value;
                  return TextEditingValue(
                    text: digits,
                    selection: TextSelection.collapsed(offset: digits.length),
                  );
                }),
              ]
            : null,
        autocorrect: !widget.secret,
        enableSuggestions: !widget.secret,
        obscureText: widget.secret && hidden,
        decoration: InputDecoration(
          labelText: widget.label,
          helperText: widget.hint,
          helperMaxLines: 4,
          errorMaxLines: 5,
          filled: true,
          fillColor: white,
          border: border,
          enabledBorder: border,
          floatingLabelBehavior: widget.phone
              ? FloatingLabelBehavior.always
              : FloatingLabelBehavior.auto,
          prefixText: widget.phone ? '+977 ' : null,
          suffixIcon: widget.secret
              ? IconButton(
                  tooltip: hidden ? 'Show password' : 'Hide password',
                  onPressed: () => setState(() => hidden = !hidden),
                  icon: Icon(
                    hidden
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                )
              : null,
        ),
      ),
    );
  }
}
