import 'dart:async';
import 'dart:developer';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/widgets/empty_state.dart';
import 'package:orbit/presentation/people/photo/photo_fitting.dart';
import 'package:orbit/presentation/people/photo/photo_frame.dart';

/// Fits a chosen picture into the round avatar: drag to move, pinch or
/// scroll to zoom (vault: D059). Closes with the JPEG to save, or with
/// nothing when left.
@RoutePage()
class PhotoFitScreen extends StatefulWidget {
  const PhotoFitScreen({required this.bytes, super.key});

  /// The chosen file.
  final Uint8List bytes;

  @override
  State<PhotoFitScreen> createState() => _PhotoFitScreenState();
}

/// Stateful for the opened picture and where it was dragged to.
class _PhotoFitScreenState extends State<PhotoFitScreen> {
  /// A large window is easy to aim in; wider than this it no longer fits a
  /// desktop window with the button below it.
  static const double _maxSide = 420;

  final _position = TransformationController();
  ui.Image? _picture;
  bool _failed = false;
  bool _isSaving = false;

  /// The window's side the position belongs to: it starts centred, and
  /// again when the window changes size.
  double? _side;

  @override
  void initState() {
    super.initState();
    unawaited(_open());
  }

  Future<void> _open() async {
    try {
      final picture = await PhotoFitting.open(widget.bytes);
      if (!mounted) return picture.dispose();
      setState(() => _picture = picture);
    } on Object catch (error) {
      // The decoder's own error: a format this device can't read, or a
      // damaged file.
      log('PhotoFitScreen: $error');
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _use() async {
    setState(() => _isSaving = true);
    final picture = _picture!;
    final jpeg = await PhotoFitting.crop(
      picture,
      PhotoFrame.visiblePart(picture, _side!, _position),
    );
    if (mounted) Navigator.of(context).pop(jpeg);
  }

  @override
  void dispose() {
    _position.dispose();
    _picture?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final picture = _picture;
    return Scaffold(
      appBar: AppBar(
        leading: const CloseButton(),
        title: const Text('Fit the photo'),
      ),
      body: _failed
          ? const EmptyState(
              icon: Icons.broken_image_outlined,
              title: 'Couldn’t open this picture',
              message: 'Try another one, or a screenshot of it.',
            )
          : picture == null
          ? const SizedBox.shrink()
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(OrbitSpacing.screen),
                child: Column(
                  children: [
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final side = math.min(
                            constraints.biggest.shortestSide,
                            _maxSide,
                          );
                          if (side != _side) {
                            _side = side;
                            _position.value = PhotoFrame.centred(picture, side);
                          }
                          return Center(
                            child: PhotoFrame(
                              picture: picture,
                              side: side,
                              controller: _position,
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: OrbitSpacing.md),
                    Text(
                      'Drag to move, pinch or scroll to zoom',
                      textAlign: TextAlign.center,
                      style: context.text.bodyMedium?.copyWith(
                        color: context.colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: OrbitSpacing.md),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _isSaving ? null : _use,
                        child: const Text('Use photo'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
