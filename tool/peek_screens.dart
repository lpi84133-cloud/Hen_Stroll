// ignore_for_file: avoid_print
import 'dart:io';
import 'package:image/image.dart' as img;

void main() {
  final List<String> files = <String>[
    'assets/Vertical_Notifications_Screen.webp',
    'assets/Horizontal_Notifications_Screen.webp',
    'assets/Vertical_Nowifi_Screen.webp',
    'assets/Horizontal_Nowifi_Screen.webp',
  ];
  Directory('build/screens_preview').createSync(recursive: true);
  for (final String path in files) {
    final img.Image? decoded = img.decodeWebP(File(path).readAsBytesSync());
    if (decoded == null) {
      stderr.writeln('skip: $path');
      continue;
    }
    final String name = path.split('/').last.replaceAll('.webp', '.png');
    File('build/screens_preview/$name').writeAsBytesSync(img.encodePng(decoded));
    print('${decoded.width}x${decoded.height}  $name');
  }
}
