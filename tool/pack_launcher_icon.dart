// ignore_for_file: avoid_print
// ============================================================
// pack_launcher_icon — prepares the three PNGs consumed by
// flutter_launcher_icons from a single source (`assets/icon2.png`).
//
//   • hen_launch.png       — full-bleed square icon (1024×1024).
//   • hen_launch_bg.png    — full-bleed background layer (1024×1024).
//   • hen_launch_fg.png    — 1024×1024 canvas with the artwork
//                             shrunk to ~66 % so it sits inside the
//                             Android adaptive icon safe zone.
//
// Run:  dart run tool/pack_launcher_icon.dart
// Then: dart run flutter_launcher_icons
// ============================================================

import 'dart:io';
import 'package:image/image.dart' as img;

const int _canvas = 1024;
const double _safeZone = 0.66; // Android adaptive icon safe zone.

void main() {
  final File src = File('assets/icon2.png');
  if (!src.existsSync()) {
    stderr.writeln('missing assets/icon2.png');
    exit(1);
  }

  final img.Image raw = img.decodePng(src.readAsBytesSync())!;
  final img.Image square = _fitSquare(raw, _canvas);

  Directory('assets/generated').createSync(recursive: true);

  File('assets/generated/hen_launch.png')
      .writeAsBytesSync(img.encodePng(square));

  File('assets/generated/hen_launch_bg.png')
      .writeAsBytesSync(img.encodePng(square));

  final int fgSide = (_canvas * _safeZone).round();
  final img.Image fgShrunk = img.copyResize(
    square,
    width: fgSide,
    height: fgSide,
    interpolation: img.Interpolation.cubic,
  );
  final img.Image fgCanvas =
      img.Image(width: _canvas, height: _canvas, numChannels: 4);
  img.fill(fgCanvas, color: img.ColorRgba8(0, 0, 0, 0));
  final int offset = ((_canvas - fgSide) / 2).round();
  img.compositeImage(fgCanvas, fgShrunk, dstX: offset, dstY: offset);

  File('assets/generated/hen_launch_fg.png')
      .writeAsBytesSync(img.encodePng(fgCanvas));

  print('ok: assets/generated/hen_launch{,_bg,_fg}.png');
}

img.Image _fitSquare(img.Image src, int side) {
  final int short = src.width < src.height ? src.width : src.height;
  final img.Image cropped = img.copyCrop(
    src,
    x: ((src.width - short) / 2).round(),
    y: ((src.height - short) / 2).round(),
    width: short,
    height: short,
  );
  return img.copyResize(
    cropped,
    width: side,
    height: side,
    interpolation: img.Interpolation.cubic,
  );
}
