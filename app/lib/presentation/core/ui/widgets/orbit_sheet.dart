import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/layout/breakpoints.dart';

/// Sheets on phones, centred dialogs on wide screens (vault: D039): a
/// sheet sliding up the whole width of a desktop window looks lost.
abstract final class OrbitSheet {
  /// As wide as a roomy phone: the sheets were made for that.
  static const double dialogWidth = 560;

  /// Leaves some of the page in view above and below.
  static const double _dialogHeightShare = 0.85;

  /// Whether sheets open as dialogs here.
  static bool opensAsDialog(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= OrbitBreakpoints.navigationRail;

  /// Opens [builder] as a bottom sheet or a dialog. The content scrolls
  /// itself and sizes to fit, as in a sheet.
  static Future<T?> show<T>({
    required BuildContext context,
    required WidgetBuilder builder,
    bool showDragHandle = true,
  }) {
    if (!opensAsDialog(context)) {
      // Scroll-controlled, so a sheet can be as tall as its content
      // (a plain one stops at 9/16 of the screen).
      return showModalBottomSheet<T>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: showDragHandle,
        builder: builder,
      );
    }
    return showDialog<T>(
      context: context,
      builder: (dialogContext) => Dialog(
        clipBehavior: Clip.antiAlias,
        insetPadding: const EdgeInsets.all(OrbitSpacing.xl),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: dialogWidth,
            maxHeight:
                MediaQuery.sizeOf(dialogContext).height * _dialogHeightShare,
          ),
          // Where a sheet has its drag handle.
          child: Padding(
            padding: const EdgeInsets.only(top: OrbitSpacing.xl),
            child: builder(dialogContext),
          ),
        ),
      ),
    );
  }

  /// For a sheet whose list drags it ([DraggableScrollableSheet]) on
  /// phones; in a dialog the list just scrolls, with no controller.
  static Future<T?> showDraggable<T>({
    required BuildContext context,
    required double maxSize,
    required double closeBelow,
    required Widget Function(BuildContext, ScrollController?) builder,
  }) => show<T>(
    context: context,
    builder: (sheetContext) => opensAsDialog(sheetContext)
        ? builder(sheetContext, null)
        : DraggableScrollableSheet(
            expand: false,
            initialChildSize: maxSize,
            maxChildSize: maxSize,
            minChildSize: closeBelow,
            builder: builder,
          ),
  );
}
