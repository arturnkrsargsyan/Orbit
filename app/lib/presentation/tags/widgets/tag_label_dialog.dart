import 'package:material_ui/material_ui.dart';
import 'package:orbit_core/orbit_core.dart';

/// Asks for a tag's label, to add one or rename it. Completes with the
/// label, or null when cancelled or left blank.
Future<String?> showTagLabelDialog(
  BuildContext context, {
  required String title,
  required String hint,
  required String action,
  String initial = '',
}) => showDialog<String>(
  context: context,
  builder: (_) => _TagLabelDialog(
    title: title,
    hint: hint,
    action: action,
    initial: initial,
  ),
);

/// Stateful for the text field's controller.
class _TagLabelDialog extends StatefulWidget {
  const _TagLabelDialog({
    required this.title,
    required this.hint,
    required this.action,
    required this.initial,
  });

  final String title;
  final String hint;
  final String action;
  final String initial;

  @override
  State<_TagLabelDialog> createState() => _TagLabelDialogState();
}

class _TagLabelDialogState extends State<_TagLabelDialog> {
  late final _label = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _label.dispose();
    super.dispose();
  }

  bool get _hasLabel => TagLabel.normalise(_label.text).isNotEmpty;

  void _done() {
    if (_hasLabel) Navigator.of(context).pop(TagLabel.normalise(_label.text));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _label,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(hintText: widget.hint),
        onChanged: (_) => setState(() {}),
        onSubmitted: (_) => _done(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _hasLabel ? _done : null,
          child: Text(widget.action),
        ),
      ],
    );
  }
}
