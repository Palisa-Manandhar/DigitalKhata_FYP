import 'package:material_ui/material_ui.dart';
import 'package:digital_khata/core/theme/app_colors.dart';

class StockIllustration extends StatelessWidget {
  const StockIllustration({required this.width, super.key});
  final double width;
  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: 'Three shelves with a low stock row and a reorder arrow',
    child: CustomPaint(
      size: Size(width, width * 200 / 260),
      painter: const _Scene(),
    ),
  );
}

class _Scene extends CustomPainter {
  const _Scene();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 260);
    void box(num x, num y, num w, num h, double radius, Color color) =>
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(
              x.toDouble(),
              y.toDouble(),
              w.toDouble(),
              h.toDouble(),
            ),
            Radius.circular(radius),
          ),
          Paint()..color = color,
        );
    void dot(num x, num y, double radius, Color color) => canvas.drawCircle(
      Offset(x.toDouble(), y.toDouble()),
      radius,
      Paint()..color = color,
    );
    void line(num x, num y, num endX, num endY, Color color, double width) =>
        canvas.drawLine(
          Offset(x.toDouble(), y.toDouble()),
          Offset(endX.toDouble(), endY.toDouble()),
          Paint()
            ..color = color
            ..strokeWidth = width
            ..strokeCap = StrokeCap.round,
        );
    box(24, 22, 204, 166, 10, navy);
    box(26, 24, 200, 162, 8, mint);
    const colors = [teal, tealLight, navy, mintDeep, tealDark];
    for (var row = 0; row < 3; row++) {
      final bottom = 78 + 54 * row;
      box(25, bottom, 202, 2, 1, navy);
      for (var i = 0; i < (row == 1 ? 2 : 5); i++) {
        final h = 28 + (i * 7 + row * 11) % 17;
        box(34 + i * 38, bottom - h, 32, h, 4, colors[(i + row) % 5]);
        box(44 + i * 38, bottom - h, 11, 9, 1, white.withValues(alpha: .65));
      }
    }
    dot(218, 34, 30, teal);
    line(218, 49, 218, 20, white, 4);
    line(206, 32, 218, 20, white, 4);
    line(230, 32, 218, 20, white, 4);
  }

  @override
  bool shouldRepaint(_Scene oldDelegate) => false;
}
