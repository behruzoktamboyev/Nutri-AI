import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;


import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutri_ai/app/nutri_zoom_flood_overlay.dart';

const int _w = 540;
const int _h = 1200;

void _drawMockApp(Canvas canvas, double w, double h) {
  final paint = Paint()..style = PaintingStyle.fill;
  canvas.drawRect(
    Rect.fromLTWH(0, 0, w, h),
    paint..color = const Color(0xFFF4F7F2),
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTWH(36, 220, w - 72, 380),
      const Radius.circular(28),
    ),
    paint..color = const Color(0xFFFFFFFF),
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTWH(70, 270, w - 140, 54),
      const Radius.circular(18),
    ),
    paint..color = const Color(0xFF0F3D2E),
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTWH(70, 360, w - 140, 140),
      const Radius.circular(24),
    ),
    paint..color = const Color(0xFFDDF3E6),
  );
  canvas.drawCircle(
    Offset(w / 2, 680),
    74,
    paint..color = const Color(0xFF52B788),
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTWH(70, 800, w - 140, 24),
      const Radius.circular(12),
    ),
    paint..color = const Color(0xFF93A89D),
  );
}

Future<ByteData> _renderFrame(double t) async {
  final recorder = ui.PictureRecorder();
  final size = Size(_w.toDouble(), _h.toDouble());
  final canvas = Canvas(recorder, Offset.zero & size);
  _drawMockApp(canvas, _w.toDouble(), _h.toDouble());
  if (t < 1.0) {
    NutriZoomFloodPainter(progress: t).paint(canvas, size);
  }
  final picture = recorder.endRecording();
  final image = await picture.toImage(_w, _h);
  final raw = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  picture.dispose();
  final outDir = Directory('../tools/zoom_flood_qa')
    ..createSync(recursive: true);
  File('${outDir.path}/zoom_${t.toStringAsFixed(2)}.png')
      .writeAsBytesSync(png!.buffer.asUint8List());
  return raw!;
}

void _expectPixel(ByteData data, int x, int y, int r, int g, int b, int a) {
  final i = (y * _w + x) * 4;
  expect(data.getUint8(i), r, reason: 'R at ($x,$y)');
  expect(data.getUint8(i + 1), g, reason: 'G at ($x,$y)');
  expect(data.getUint8(i + 2), b, reason: 'B at ($x,$y)');
  expect(data.getUint8(i + 3), a, reason: 'A at ($x,$y)');
}

void main() {
  test('zoom-flood 20:9 frames + solid flood corner assertion', () async {
    const times = <double>[
      0.00,
      0.18,
      0.36,
      0.48,
      0.56,
      0.65,
      0.72,
      0.85,
      1.00,
    ];
    final frames = <double, ByteData>{};
    for (final t in times) {
      frames[t] = await _renderFrame(t);
    }

    // Frame 0 matches native splash black exactly.
    _expectPixel(frames[0.00]!, 0, 0, 0, 0, 0, 255);
    _expectPixel(frames[0.00]!, _w ~/ 2, _h ~/ 2, 0, 0, 0, 255);

    // Peak hold at t=0.72: 100% solid #5DB389 across all 4 corners + center.
    for (final pt in <List<int>>[
      [0, 0],
      [_w - 1, 0],
      [0, _h - 1],
      [_w - 1, _h - 1],
      [_w ~/ 2, _h ~/ 2],
    ]) {
      _expectPixel(frames[0.72]!, pt[0], pt[1], 0x5D, 0xB3, 0x89, 255);
    }

    // Overlay fully gone at t=1.00: mock app background visible.
    _expectPixel(frames[1.00]!, 5, 5, 0xF4, 0xF7, 0xF2, 255);
  });
}
