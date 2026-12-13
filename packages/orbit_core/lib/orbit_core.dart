/// Orbit's domain and data layers, shared by every platform.
///
/// The app imports only this file (and `testing.dart` in tests).
library;

export 'src/di/orbit_core_di.module.dart';
export 'src/domain/core/clock.dart';
export 'src/domain/core/failure.dart';
export 'src/domain/core/id_generator.dart';
export 'src/domain/core/result.dart';
export 'src/domain/core/value_objects/local_date.dart';
export 'src/domain/core/value_objects/local_moment.dart';
export 'src/domain/core/value_objects/partial_date.dart';
export 'src/domain/core/value_objects/score.dart';
export 'src/domain/data/i_data_reset_repository.dart';
export 'src/domain/insights/mood_effect.dart';
export 'src/domain/interactions/i_interaction_repository.dart';
export 'src/domain/interactions/interaction.dart';
export 'src/domain/interactions/interaction_input.dart';
export 'src/domain/interactions/interaction_type.dart';
export 'src/domain/moods/i_mood_repository.dart';
export 'src/domain/moods/mood_entry.dart';
export 'src/domain/moods/mood_input.dart';
export 'src/domain/people/i_person_repository.dart';
export 'src/domain/people/people_sort.dart';
export 'src/domain/people/person.dart';
export 'src/domain/people/person_input.dart';
export 'src/domain/plans/i_plan_repository.dart';
export 'src/domain/plans/plan.dart';
export 'src/domain/plans/plan_status.dart';
export 'src/domain/plans/plan_when.dart';
export 'src/domain/relations/i_relation_repository.dart';
export 'src/domain/relations/relation.dart';
export 'src/domain/settings/appearance.dart';
export 'src/domain/settings/i_settings_repository.dart';
export 'src/domain/sync/device_identity.dart';
export 'src/domain/sync/hlc.dart';
export 'src/domain/tags/i_tag_repository.dart';
export 'src/domain/tags/tag.dart';
export 'src/domain/tags/tag_kind.dart';
export 'src/infrastructure/database/orbit_database.dart' show OrbitDatabase;
