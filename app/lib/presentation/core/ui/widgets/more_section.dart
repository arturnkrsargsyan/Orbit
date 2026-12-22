import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';

/// The part of a form that waits until wanted (vault: D052). Closed, it
/// names what's inside, so nothing seems to be missing.
///
/// Stateful only for being open. The fields' values and controllers belong
/// to the form, so closing it loses nothing.
class MoreSection extends StatefulWidget {
  const MoreSection({
    required this.contents,
    required this.children,
    this.startsOpen = false,
    this.canClose = true,
    super.key,
  });

  /// What's inside, in a few words: "What went well, mistakes, tags".
  final String contents;
  final List<Widget> children;

  /// Open from the start, when something inside is already filled in.
  final bool startsOpen;

  /// False while something inside needs fixing before the form can be
  /// saved: closed, there would be no telling why Save is off.
  final bool canClose;

  @override
  State<MoreSection> createState() => _MoreSectionState();
}

class _MoreSectionState extends State<MoreSection> {
  late bool _isOpen = widget.startsOpen;

  static const _duration = Duration(milliseconds: 200);

  void _toggle() => setState(() => _isOpen = !_isOpen);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AnimatedSize(
      duration: _duration,
      alignment: Alignment.topCenter,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            expanded: _isOpen,
            child: InkWell(
              onTap: _isOpen && !widget.canClose ? null : _toggle,
              borderRadius: OrbitRadii.mdAll,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: OrbitSpacing.md),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('More', style: context.text.titleMedium),
                          if (!_isOpen)
                            Text(
                              widget.contents,
                              style: context.text.bodySmall?.copyWith(
                                color: colors.textSecondary,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: OrbitSpacing.sm),
                    Icon(
                      _isOpen ? Icons.expand_less : Icons.expand_more,
                      color: colors.textSecondary,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_isOpen) ...[
            const SizedBox(height: OrbitSpacing.sm),
            ...widget.children,
          ],
        ],
      ),
    );
  }
}
