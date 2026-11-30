import '../entities/dose_event.dart';
import '../entities/dose_time.dart';

abstract interface class DoseEventRepository {
  Future<List<DoseEvent>> getByDate(DateTime date);

  Future<void> save(DoseEvent event);

  Future<void> remove({
    required int medicationId,
    required DateTime date,
    required DoseTime time,
  });

  Future<void> removeAllOf(int medicationId);
}
