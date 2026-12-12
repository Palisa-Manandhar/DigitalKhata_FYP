import 'package:material_ui/material_ui.dart';

class AppButton extends StatelessWidget {
  const AppButton(this.label, this.onTap, {this.outlined = false, super.key});
  final String label;
  final VoidCallback onTap;
  final bool outlined;
  @override
  Widget build(BuildContext context) {
    final text = Text(
      label,
      textAlign: TextAlign.center,
      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
    );
    return ConstrainedBox(
      constraints: const BoxConstraints(
        minWidth: double.infinity,
        minHeight: 52,
      ),
      child: outlined
          ? OutlinedButton(onPressed: onTap, child: text)
          : FilledButton(onPressed: onTap, child: text),
    );
  }
}
