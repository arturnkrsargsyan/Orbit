import 'package:auto_route/auto_route.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/appearance/appearance_holder_cubit.dart';
import 'package:orbit/presentation/core/extensions/theme_preference_x.dart';
import 'package:orbit/presentation/core/router/app_router.gr.dart';
import 'package:orbit/presentation/settings/widgets/settings_row.dart';

/// Opens Appearance; says light, dark or system.
class AppearanceRow extends StatelessWidget {
  const AppearanceRow({super.key});

  @override
  Widget build(BuildContext context) => SettingsRow(
    icon: Icons.contrast,
    title: 'Appearance',
    value: context.select(
      (AppearanceHolderCubit cubit) => cubit.state.theme.label,
    ),
    onTap: () => context.router.push(const AppearanceRoute()),
  );
}
