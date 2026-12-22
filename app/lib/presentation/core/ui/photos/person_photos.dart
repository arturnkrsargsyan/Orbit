import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/people/person_photos_watcher/person_photos_watcher_cubit.dart';
import 'package:orbit/presentation/core/ui/photos/person_photo_image.dart';

/// Hands every avatar below it its person's photo. Where there is none
/// above (a widget shown alone), everyone has initials.
class PersonPhotos extends InheritedWidget {
  const PersonPhotos({
    required this.versions,
    required this.load,
    required super.child,
    super.key,
  });

  /// Person ID to the version of their photo.
  final Map<String, String> versions;
  final Future<Uint8List?> Function(String personId) load;

  /// The photo of [personId], or null without one.
  static ImageProvider? of(BuildContext context, String personId) => context
      .dependOnInheritedWidgetOfExactType<PersonPhotos>()
      ?._imageOf(personId);

  /// Everyone's photo, by person ID.
  static Map<String, ImageProvider> allOf(BuildContext context) {
    final photos = context.dependOnInheritedWidgetOfExactType<PersonPhotos>();
    return {
      for (final id in photos?.versions.keys ?? const <String>[])
        id: photos!._imageOf(id)!,
    };
  }

  ImageProvider? _imageOf(String personId) => switch (versions[personId]) {
    final version? => PersonPhotoImage(
      personId: personId,
      version: version,
      load: load,
    ),
    null => null,
  };

  @override
  bool updateShouldNotify(PersonPhotos oldWidget) =>
      !mapEquals(oldWidget.versions, versions);
}

/// [PersonPhotos] kept up to date from the app's [PersonPhotosWatcherCubit].
class PersonPhotosScope extends StatelessWidget {
  const PersonPhotosScope({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<PersonPhotosWatcherCubit, Map<String, String>>(
        builder: (context, versions) => PersonPhotos(
          versions: versions,
          load: context.read<PersonPhotosWatcherCubit>().load,
          child: child,
        ),
      );
}
