import 'package:material_ui/material_ui.dart';
import 'package:digital_khata/core/theme/app_colors.dart';

class PageDots extends StatelessWidget {
  const PageDots(this.index, this.count, {super.key});
  final int index, count;
  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Page ${index + 1} of $count',
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 7,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 230),
            width: i == index ? 24 : 8,
            height: 8,
            decoration: BoxDecoration(
              color: i == index ? navy : lightGrey,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
      ],
    ),
  );
}
