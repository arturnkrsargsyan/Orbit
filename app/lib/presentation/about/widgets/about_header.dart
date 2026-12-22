import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Orbit's mark, name, what it is, and the version installed.
class AboutHeader extends StatelessWidget {
  const AboutHeader({super.key});

  static const String _name = 'Orbit';
  static const String _tagline =
      'A private journal for your mood and your relationships.';

  static const double _markSize = 56;

  /// "0.1.0 (1)".
  static String _version(PackageInfo info) => info.buildNumber.isEmpty
      ? info.version
      : '${info.version} (${info.buildNumber})';

  @override
  Widget build(BuildContext context) => Column(
    children: [
      const SizedBox(height: OrbitSpacing.lg),
      Icon(Icons.blur_circular, size: _markSize, color: context.colors.accent),
      const SizedBox(height: OrbitSpacing.md),
      Text(
        _name,
        textAlign: TextAlign.center,
        style: context.text.headlineSmall?.copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: OrbitSpacing.xs),
      Text(
        _tagline,
        textAlign: TextAlign.center,
        style: context.text.bodyMedium?.copyWith(
          color: context.colors.textSecondary,
        ),
      ),
      const SizedBox(height: OrbitSpacing.xs),
      FutureBuilder<PackageInfo>(
        future: PackageInfo.fromPlatform(),
        builder: (context, snapshot) {
          final info = snapshot.data;
          return Text(
            // A space keeps the line's height until the version is known.
            info == null ? ' ' : 'Version ${_version(info)}',
            textAlign: TextAlign.center,
            style: context.text.labelMedium?.copyWith(
              color: context.colors.textSecondary,
            ),
          );
        },
      ),
    ],
  );
}
