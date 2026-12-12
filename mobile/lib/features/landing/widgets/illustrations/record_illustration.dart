import 'package:material_ui/material_ui.dart';
import 'package:digital_khata/core/theme/app_colors.dart';

class RecordIllustration extends StatelessWidget {
  const RecordIllustration({required this.width, super.key});
  final double width;
  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: 'Phone confirming a sale at a shop counter',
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
    box(25, 4, 210, 192, 38, mintDeep);
    box(17, 27, 226, 18, 8, tealDark);
    box(14, 14, 232, 23, 11, teal);
    box(18, 155, 224, 39, 10, navy);
    box(12, 150, 236, 11, 5, teal);
    box(39, 91, 45, 59, 5, white);
    for (var i = 0; i < 4; i++) {
      box(46, 102 + i * 10, i == 3 ? 19 : 30, 4, 2, lightGrey);
    }
    box(90, 49, 80, 104, 13, navy);
    box(92, 51, 76, 100, 11, white);
    box(118, 55, 24, 4, 2, navy);
    dot(130, 86, 19, teal);
    line(121, 86, 128, 93, white, 4);
    line(128, 93, 140, 79, white, 4);
    box(106, 114, 48, 5, 2, tealLight);
    box(106, 125, 35, 5, 2, tealLight);
    dot(199, 129, 21, teal);
    dot(199, 129, 14, tealLight);
  }

  @override
  bool shouldRepaint(_Scene oldDelegate) => false;
}
