import 'package:material_ui/material_ui.dart';
import 'package:digital_khata/core/theme/app_colors.dart';
import 'package:digital_khata/core/api/api_exception.dart';

class ShopLoading extends StatelessWidget {
  const ShopLoading({super.key});
  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Loading',
    child: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        for (int i = 0; i < 5; i++)
          Container(
            height: 52,
            margin: const EdgeInsets.only(bottom: 14),
            color: divider,
          ),
      ],
    ),
  );
}

class ShopError extends StatelessWidget {
  const ShopError(this.error, this.retry, {super.key});
  final Object error;
  final VoidCallback retry;
  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        spacing: 14,
        children: [
          Text(
            error is ApiException
                ? (error as ApiException).message
                : 'We couldn’t load this page.',
            textAlign: TextAlign.center,
          ),
          FilledButton(
            onPressed: retry,
            style: FilledButton.styleFrom(backgroundColor: teal),
            child: const Text('Try again'),
          ),
        ],
      ),
    ),
  );
}

class ShopButton extends StatelessWidget {
  const ShopButton(this.title, this.onPressed, {super.key});
  final String title;
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
    child: SizedBox(
      width: double.infinity,
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: teal,
          minimumSize: const Size(0, 52),
        ),
        onPressed: onPressed,
        child: Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
    ),
  );
}
