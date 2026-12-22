import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/appearance/appearance_holder_cubit.dart';
import 'package:orbit/application/people/person_photos_watcher/person_photos_watcher_cubit.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/core/ui/photos/person_photos.dart';

/// Cubits that live for the whole app.
class AppGlobalProviders extends StatelessWidget {
  const AppGlobalProviders({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<AppearanceHolderCubit>.value(
          value: Locator.appearanceHolderCubit,
        ),
        BlocProvider<PersonPhotosWatcherCubit>(
          create: (_) => Locator.personPhotosWatcherCubit..start(),
        ),
      ],
      child: PersonPhotosScope(child: child),
    );
  }
}
