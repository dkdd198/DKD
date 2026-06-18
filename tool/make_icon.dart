/// Run: dart run tool/make_icon.dart
/// Creates launcher icon: logo centred on navy (#1A2F6E) background, no white box.
import 'dart:io';
import 'package:image/image.dart' as img;

void main() {
  const src = 'assets/images/pounds_logo.png';
  const dst = 'assets/images/pounds_logo_icon.png';

  final bytes = File(src).readAsBytesSync();
  final original = img.decodeImage(bytes)!;

  const canvasSize = 1024;
  final padding = (canvasSize * 0.15).round(); // 15% padding each side
  final logoSize = canvasSize - 2 * padding;

  // Navy background: #1A2F6E
  final canvas = img.Image(width: canvasSize, height: canvasSize, numChannels: 4);
  img.fill(canvas, color: img.ColorRgba8(26, 47, 110, 255));

  // Resize logo (preserve transparency)
  final resized = img.copyResize(
    original,
    width: logoSize,
    height: logoSize,
    interpolation: img.Interpolation.cubic,
  );

  // Composite centred
  img.compositeImage(canvas, resized, dstX: padding, dstY: padding);

  File(dst).writeAsBytesSync(img.encodePng(canvas));
  print('Created $dst — ${canvasSize}x${canvasSize}, ${padding}px padding, navy bg');
}
