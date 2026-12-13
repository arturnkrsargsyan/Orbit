import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';

/// A heading that starts a group of fields in a full-screen form.
class FormSectionTitle extends StatelessWidget {
  const FormSectionTitle(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
        top: OrbitSpacing.xxl,
        bottom: OrbitSpacing.md,
      ),
      child: Text(title, style: context.text.titleMedium),
    );
  }
}
