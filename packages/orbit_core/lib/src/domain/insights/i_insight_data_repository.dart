import 'package:orbit_core/src/domain/core/result.dart';
import 'package:orbit_core/src/domain/insights/insight_data.dart';

/// Everything the insights need, as one stream that updates when any of
/// it changes.
abstract interface class IInsightDataRepository {
  Stream<Result<InsightData>> watch();
}
