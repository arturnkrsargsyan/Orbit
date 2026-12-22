import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';

/// A picture to drag and zoom behind a round window. It always covers the
/// whole window, so no fit leaves an empty edge.
class PhotoFrame extends StatelessWidget {
  const PhotoFrame({
    required this.picture,
    required this.side,
    required this.controller,
    super.key,
  });

  final ui.Image picture;

  /// The window's width and height.
  final double side;

  /// Where the picture is; read back with [visiblePart].
  final TransformationController controller;

  /// Close enough for one face out of a group photo.
  static const double _maxZoom = 6;

  /// How far what's outside the circle steps back.
  static const double _shade = 0.6;

  /// The picture's scale when it just covers the window.
  static double _coverScale(ui.Image picture, double side) =>
      side /
      Size(picture.width.toDouble(), picture.height.toDouble()).shortestSide;

  /// The picture centred in the window, to start from.
  static Matrix4 centred(ui.Image picture, double side) {
    final scale = _coverScale(picture, side);
    return Matrix4.translationValues(
      (side - picture.width * scale) / 2,
      (side - picture.height * scale) / 2,
      0,
    );
  }

  /// The square of [picture] the window shows now, in its own pixels.
  static Rect visiblePart(
    ui.Image picture,
    double side,
    TransformationController controller,
  ) {
    final scale = _coverScale(picture, side);
    return Rect.fromPoints(
      controller.toScene(Offset.zero) / scale,
      controller.toScene(Offset(side, side)) / scale,
    );
  }

  @override
  Widget build(BuildContext context) {
    final scale = _coverScale(picture, side);
    return SizedBox.square(
      dimension: side,
      child: Stack(
        fit: StackFit.expand,
        children: [
          InteractiveViewer(
            transformationController: controller,
            constrained: false,
            minScale: 1,
            maxScale: _maxZoom,
            child: SizedBox(
              width: picture.width * scale,
              height: picture.height * scale,
              child: RawImage(
                image: picture,
                fit: BoxFit.fill,
                filterQuality: FilterQuality.medium,
              ),
            ),
          ),
          IgnorePointer(
            child: CustomPaint(
              painter: _RoundWindowPainter(
                shade: context.colors.background.withValues(alpha: _shade),
                edge: context.colors.accent,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Shades the corners outside the circle that avatars will show.
class _RoundWindowPainter extends CustomPainter {
  const _RoundWindowPainter({required this.shade, required this.edge});

  final Color shade;
  final Color edge;

  static const double _edgeWidth = 2;

  @override
  void paint(Canvas canvas, Size size) {
    final window = Offset.zero & size;
    canvas
      ..drawPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(window)
          ..addOval(window),
        Paint()..color = shade,
      )
      ..drawOval(
        window.deflate(_edgeWidth / 2),
        Paint()
          ..color = edge
          ..style = PaintingStyle.stroke
          ..strokeWidth = _edgeWidth,
      );
  }

  @override
  bool shouldRepaint(_RoundWindowPainter old) =>
      old.shade != shade || old.edge != edge;
}
