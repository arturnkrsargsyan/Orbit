import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/about/widgets/privacy_point.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/widgets/section_label.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// What Orbit is, its version, privacy in short and the open-source
/// licences (vault: Basic screens, Privacy).
@RoutePage()
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const String _name = 'Orbit';
  static const String _tagline =
      'A private journal for your mood and your relationships.';

  static const double _markSize = 56;

  /// "0.1.0 (1)".
  static String _version(PackageInfo info) => info.buildNumber.isEmpty
      ? info.version
      : '${info.version} (${info.buildNumber})';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('About')),
      body: FutureBuilder<PackageInfo>(
        future: PackageInfo.fromPlatform(),
        builder: (context, snapshot) {
          final info = snapshot.data;
          final version = info == null ? null : _version(info);
          return ListView(
            padding: const EdgeInsets.only(bottom: OrbitSpacing.xl),
            children: [
              const SizedBox(height: OrbitSpacing.xl),
              Icon(
                Icons.blur_circular,
                size: _markSize,
                color: context.colors.accent,
              ),
              const SizedBox(height: OrbitSpacing.md),
              Text(
                _name,
                textAlign: TextAlign.center,
                style: context.text.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: OrbitSpacing.xs),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: OrbitSpacing.screen,
                ),
                child: Text(
                  _tagline,
                  textAlign: TextAlign.center,
                  style: context.text.bodyMedium?.copyWith(
                    color: context.colors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(height: OrbitSpacing.xs),
              Text(
                version == null ? ' ' : 'Version $version',
                textAlign: TextAlign.center,
                style: context.text.labelMedium?.copyWith(
                  color: context.colors.textSecondary,
                ),
              ),
              const SectionLabel('Privacy'),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: OrbitSpacing.screen),
                child: Column(
                  children: [
                    PrivacyPoint(
                      icon: Icons.phone_android_outlined,
                      title: 'Everything stays on this device',
                      detail:
                          'No account, no cloud. Your moods, people and '
                          'notes live only here.',
                    ),
                    PrivacyPoint(
                      icon: Icons.visibility_off_outlined,
                      title: 'Nothing is tracked',
                      detail:
                          'No analytics, no crash reports, no internet '
                          'needed. Later, syncing your own devices will use '
                          'only your home Wi-Fi.',
                    ),
                    PrivacyPoint(
                      icon: Icons.key_outlined,
                      title: 'Backups go only where you send them',
                      detail:
                          'Protected with a password by default. Orbit keeps '
                          'the password nowhere.',
                    ),
                    PrivacyPoint(
                      icon: Icons.lock_outline,
                      title: 'Your phone’s lock keeps it safe',
                      detail:
                          'Orbit has no lock of its own: anyone using your '
                          'unlocked phone can open it.',
                    ),
                  ],
                ),
              ),
              ListTile(
                leading: const Icon(Icons.description_outlined),
                title: const Text('Open-source licences'),
                subtitle: const Text('The libraries Orbit is built with'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => showLicensePage(
                  context: context,
                  applicationName: _name,
                  applicationVersion: version,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
