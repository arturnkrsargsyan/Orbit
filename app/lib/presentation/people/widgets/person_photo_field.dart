import 'dart:typed_data';

import 'package:auto_route/auto_route.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/people/person_form_holder/person_form_holder_cubit.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/router/app_router.gr.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/photos/person_photos.dart';
import 'package:orbit/presentation/core/ui/widgets/orbit_sheet.dart';
import 'package:orbit/presentation/core/ui/widgets/person_avatar.dart';
import 'package:orbit_core/orbit_core.dart';

/// The person's photo at the top of the form: tap to choose one, or to
/// change or remove the one there (vault: D059). It saves with the form.
class PersonPhotoField extends StatelessWidget {
  const PersonPhotoField({super.key});

  /// Smaller than on the person's page: the name below is what the form is
  /// opened for.
  static const double _size = 80;

  static const double _badgeSize = 28;
  static const double _badgeIconSize = 16;

  Future<void> _onTap(
    BuildContext context, {
    required bool hasPhoto,
    required bool isSaved,
  }) async {
    final form = context.read<PersonFormHolderCubit>();
    if (hasPhoto) {
      final action = await OrbitSheet.show<_PhotoAction>(
        context: context,
        builder: (_) => const _PhotoActions(),
      );
      if (action == null || !context.mounted) return;
      if (action == _PhotoAction.remove) {
        return form.removePhoto(isSaved: isSaved);
      }
    }
    final picked = await Locator.photoPicker.pick();
    if (picked == null || !context.mounted) return;
    final fitted = await context.router.push<Uint8List>(
      PhotoFitRoute(bytes: picked),
    );
    if (fitted != null && !form.isClosed) form.setPhoto(fitted);
  }

  @override
  Widget build(BuildContext context) {
    final form = context.watch<PersonFormHolderCubit>().state;
    final editingId = form.editingId;
    final saved = editingId == null
        ? null
        : PersonPhotos.of(context, editingId);
    final photo = switch (form.photo) {
      PhotoUnchanged() => saved,
      PhotoSet(:final jpeg) => MemoryImage(jpeg),
      PhotoRemoved() => null,
    };
    final colors = context.colors;
    return Center(
      child: Tooltip(
        message: photo == null ? 'Add a photo' : 'Change or remove the photo',
        child: Semantics(
          button: true,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () => _onTap(
              context,
              hasPhoto: photo != null,
              isSaved: saved != null,
            ),
            child: Stack(
              children: [
                PersonAvatar(name: form.name, photo: photo, size: _size),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: _badgeSize,
                    height: _badgeSize,
                    decoration: BoxDecoration(
                      color: colors.accent,
                      shape: BoxShape.circle,
                      border: Border.all(color: colors.background, width: 2),
                    ),
                    child: Icon(
                      photo == null
                          ? Icons.add_a_photo_outlined
                          : Icons.edit_outlined,
                      size: _badgeIconSize,
                      color: colors.onAccent,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

enum _PhotoAction { change, remove }

class _PhotoActions extends StatelessWidget {
  const _PhotoActions();

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ListTile(
          leading: const Icon(Icons.photo_library_outlined),
          title: const Text('Choose another photo'),
          onTap: () => Navigator.of(context).pop(_PhotoAction.change),
        ),
        ListTile(
          leading: const Icon(Icons.delete_outline),
          title: const Text('Remove photo'),
          onTap: () => Navigator.of(context).pop(_PhotoAction.remove),
        ),
        const SizedBox(height: OrbitSpacing.sm),
      ],
    ),
  );
}
