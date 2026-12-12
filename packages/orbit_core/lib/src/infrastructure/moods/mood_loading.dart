import 'package:orbit_core/src/domain/moods/mood_entry.dart';
import 'package:orbit_core/src/infrastructure/database/link_writer.dart';
import 'package:orbit_core/src/infrastructure/database/orbit_database.dart';
import 'package:orbit_core/src/infrastructure/database/tag_loading.dart';
import 'package:orbit_core/src/infrastructure/moods/mood_mapper.dart';

/// Loads the tags of mood rows and turns them into [MoodEntry]s. Shared by
/// the mood and interaction repositories.
extension MoodLoading on OrbitDatabase {
  Future<List<MoodEntry>> moodEntriesFrom(List<MoodEntryRow> rows) async {
    final tags = await linkedTags(moodTagLinks, rows.map((r) => r.id));
    return [
      for (final row in rows)
        MoodMapper.toDomain(row, tags: tags[row.id] ?? const []),
    ];
  }
}
