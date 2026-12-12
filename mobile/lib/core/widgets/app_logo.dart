import 'package:material_ui/material_ui.dart';
import 'package:digital_khata/core/theme/app_colors.dart';

class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.dark = false, this.iconOnly = false});
  final bool dark, iconOnly;
  @override
  Widget build(BuildContext context) {
    if (iconOnly) {
      return const Icon(
        Icons.menu_book_outlined,
        color: navy,
        size: 30,
        semanticLabel: 'Digital Khata',
      );
    }
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Flex(
        direction: dark ? Axis.vertical : Axis.horizontal,
        mainAxisSize: MainAxisSize.min,
        spacing: 9,
        children: [
          Icon(
            Icons.menu_book_outlined,
            size: dark ? 72 : 32,
            color: dark ? white : teal,
          ),
          Text.rich(
            TextSpan(
              text: 'Digital',
              children: const [
                TextSpan(
                  text: 'Khata',
                  style: TextStyle(color: teal),
                ),
              ],
            ),
            style: TextStyle(
              fontSize: dark ? 26 : 20,
              fontWeight: FontWeight.bold,
              color: dark ? white : navy,
            ),
          ),
        ],
      ),
    );
  }
}
