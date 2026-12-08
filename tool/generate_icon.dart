import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void _paintTargetIcon(Canvas canvas, Size size, {required bool darkMode}) {
  if (darkMode) {
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF09090B), Color(0xFF18181B)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bgPaint);

    final glowPaint = Paint()
      ..color = const Color(0xFF38BDF8).withOpacity(0.18)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 54);
    canvas.drawCircle(Offset(size.width / 2, size.height / 2), 260, glowPaint);
  } else {
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF38BDF8), Color(0xFF2563EB)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bgPaint);
  }

  final center = Offset(size.width / 2, size.height / 2);
  final primaryColor = darkMode ? const Color(0xFF38BDF8) : Colors.white;
  final secondaryColor = Colors.white.withOpacity(0.92);

  final ringPaint = Paint()
    ..color = primaryColor
    ..style = PaintingStyle.stroke
    ..strokeWidth = 44
    ..strokeCap = StrokeCap.round
    ..isAntiAlias = true;
  canvas.drawCircle(center, 275, ringPaint);

  final midRingPaint = Paint()
    ..color = secondaryColor
    ..style = PaintingStyle.stroke
    ..strokeWidth = 38
    ..isAntiAlias = true;
  canvas.drawCircle(center, 165, midRingPaint);

  final centerDotPaint = Paint()
    ..color = darkMode ? const Color(0xFF38BDF8) : Colors.white
    ..style = PaintingStyle.fill
    ..isAntiAlias = true;
  canvas.drawCircle(center, 62, centerDotPaint);
}

void main() {
  testWidgets('Generar iconos principal y modo oscuro Metas Personales', (WidgetTester tester) async {
    const double size = 1024;

    final lightRecorder = ui.PictureRecorder();
    _paintTargetIcon(
      Canvas(lightRecorder, const Rect.fromLTWH(0, 0, size, size)),
      const Size(size, size),
      darkMode: false,
    );
    final lightImg = await lightRecorder.endRecording().toImage(size.toInt(), size.toInt());
    final lightBytes = await lightImg.toByteData(format: ui.ImageByteFormat.png);
    final lightFile = File('assets/app_icon.png');
    await lightFile.parent.create(recursive: true);
    await lightFile.writeAsBytes(lightBytes!.buffer.asUint8List());

    final darkRecorder = ui.PictureRecorder();
    _paintTargetIcon(
      Canvas(darkRecorder, const Rect.fromLTWH(0, 0, size, size)),
      const Size(size, size),
      darkMode: true,
    );
    final darkImg = await darkRecorder.endRecording().toImage(size.toInt(), size.toInt());
    final darkBytes = await darkImg.toByteData(format: ui.ImageByteFormat.png);
    final darkFile = File('assets/app_icon_dark.png');
    await darkFile.writeAsBytes(darkBytes!.buffer.asUint8List());

    expect(lightFile.existsSync(), isTrue);
    expect(darkFile.existsSync(), isTrue);
  });
}