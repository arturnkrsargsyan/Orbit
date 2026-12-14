import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';

/// The top of a tab: a large title, an optional subtitle and actions.
class OrbitPageHeader extends StatelessWidget implements PreferredSizeWidget {
  const OrbitPageHeader({
    required this.title,
    this.subtitle,
    this.actions = const [],
    this.onTitleTap,
    this.titleTapHint,
    this.backgroundColor,
    super.key,
  });

  final String title;
  final String? subtitle;
  final List<Widget> actions;

  /// Makes the title tappable, e.g. to pick a date.
  final VoidCallback? onTitleTap;

  /// Read by screen readers for [onTitleTap].
  final String? titleTapHint;

  /// The theme's background when null; the map passes see-through so it
  /// runs under the title.
  final Color? backgroundColor;

  /// Room for the subtitle line above a headline-size title.
  static const double height = 88;

  /// Just the headline-size title: no empty band where a subtitle would go.
  static const double compactHeight = 64;

  @override
  Size get preferredSize =>
      Size.fromHeight(subtitle == null ? compactHeight : height);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: backgroundColor,
      toolbarHeight: preferredSize.height,
      titleSpacing: OrbitSpacing.screen,
      title: _TappableTitle(
        onTap: onTitleTap,
        hint: titleTapHint,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (subtitle != null)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      subtitle!,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.labelMedium?.copyWith(
                        color: context.colors.textSecondary,
                      ),
                    ),
                  ),
                  if (onTitleTap != null)
                    Icon(
                      Icons.expand_more,
                      size: 16,
                      color: context.colors.textSecondary,
                    ),
                ],
              ),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              layoutBuilder: (current, previous) => Stack(
                alignment: Alignment.centerLeft,
                children: [...previous, ?current],
              ),
              child: Text(
                title,
                key: ValueKey(title),
                style: context.text.headlineMedium,
              ),
            ),
          ],
        ),
      ),
      actions: [
        ...actions,
        const SizedBox(width: OrbitSpacing.sm),
      ],
    );
  }
}

/// Makes the title block a button when [onTap] is given (Today opens a date
/// picker); otherwise shows it as plain text, as on People or Insights.
class _TappableTitle extends StatelessWidget {
  const _TappableTitle({
    required this.onTap,
    required this.hint,
    required this.child,
  });

  final VoidCallback? onTap;
  final String? hint;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final onTap = this.onTap;
    if (onTap == null) return child;
    return Semantics(
      button: true,
      hint: hint,
      child: InkWell(
        onTap: onTap,
        borderRadius: OrbitRadii.mdAll,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: OrbitSpacing.xs),
          child: child,
        ),
      ),
    );
  }
}
