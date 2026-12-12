import 'dart:io';

import 'package:image/image.dart' as img;

void main() {
  final icon = img.Image(width: 1024, height: 1024, numChannels: 4);
  final teal = img.ColorRgb8(31, 158, 138),
      white = img.ColorRgb8(255, 255, 255);
  img.fillRect(
    icon,
    x1: 0,
    y1: 0,
    x2: 1023,
    y2: 1023,
    radius: 210,
    color: teal,
  );
  for (int x = 0; x < 300; x++) {
    final top = (270 + 60 * x * x / 90000).round();
    for (final column in [196 + x, 827 - x]) {
      img.drawLine(
        icon,
        x1: column,
        y1: top,
        x2: column,
        y2: top + 420,
        color: white,
      );
    }
  }
  for (int i = 0; i < 3; i++) {
    img.drawLine(
      icon,
      x1: 588,
      y1: 418 + i * 76,
      x2: 768,
      y2: 392 + i * 76,
      thickness: 23,
      color: teal,
    );
  }
  Directory('assets/icon').createSync(recursive: true);
  File('assets/icon/app_icon.png').writeAsBytesSync(img.encodePng(icon));
}
