import 'package:material_ui/material_ui.dart';
import 'package:digital_khata/core/theme/app_colors.dart';

class ShopkeeperIllustration extends StatelessWidget {
  const ShopkeeperIllustration({required this.width, super.key});
  final double width;
  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: 'Smiling shopkeeper with a laptop and stocked shelves',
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
    dot(130, 108, 92, mintDeep);
    for (final x in [14, 186]) {
      final y = x == 14 ? 98 : 76;
      box(x, y, 60, 4, 2, navy);
      for (var i = 0; i < 2; i++) {
        final left = x + 6 + i * 25;
        box(left, y - 28 - i * 9, 20, 28 + i * 9, 5, i == 0 ? tealLight : teal);
        box(left, y - 30 - i * 9, 20, 6, 2, navy);
        box(left + 4, y - 17, 12, 8, 2, white);
      }
    }
    box(76, 90, 108, 89, 38, teal);
    box(119, 72, 22, 30, 10, skin);
    dot(130, 53, 34, hair);
    dot(99, 62, 6, skin);
    dot(161, 62, 6, skin);
    dot(130, 60, 31, skin);
    canvas.drawPath(
      Path()
        ..moveTo(98, 58)
        ..quadraticBezierTo(127, 53, 141, 36)
        ..quadraticBezierTo(150, 51, 162, 54)
        ..quadraticBezierTo(160, 17, 129, 20)
        ..quadraticBezierTo(98, 21, 98, 58),
      Paint()..color = hair,
    );
    for (final x in [118, 142]) {
      dot(x, 60, 2.4, hair);
    }
    canvas.drawArc(
      const Rect.fromLTWH(121, 64, 18, 13),
      .25,
      2.64,
      false,
      Paint()
        ..color = hair
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke,
    );
    box(9, 158, 242, 27, 8, navy);
    for (final x in [77, 165]) {
      line(x + 9, 134, x + 9, 151, skin, 17);
      line(x + 9, 151, 130, 151, skin, 17);
    }
    box(94, 115, 72, 45, 5, navy);
    box(96, 117, 68, 40, 4, lightGrey);
    dot(130, 137, 5, white);
  }

  @override
  bool shouldRepaint(_Scene oldDelegate) => false;
}
