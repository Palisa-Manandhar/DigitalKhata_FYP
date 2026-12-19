import 'package:material_ui/material_ui.dart';
import 'package:digital_khata/core/theme/app_colors.dart';

class PlaceholderTabScreen extends StatelessWidget {
  const PlaceholderTabScreen(this.name, {super.key});
  final String name;
  @override
  Widget build(BuildContext context) => SafeArea(
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          Text(
            name,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 22,
              color: navy,
            ),
          ),
          const Text('Coming soon'),
        ],
      ),
    ),
  );
}
