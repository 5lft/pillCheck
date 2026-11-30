import '../../domain/entities/dose_event.dart';
import '../../domain/entities/dose_time.dart';
import '../../domain/repositories/dose_event_repository.dart';
import '../datasources/dose_event_local_data_source.dart';
import '../models/dose_event_model.dart';

class DoseEventRepositoryImpl implements DoseEventRepository {
  const DoseEventRepositoryImpl(this._local);

  final DoseEventLocalDataSource _local;

  @override
  Future<List<DoseEvent>> getByDate(DateTime date) async => _local
      .getByDateKey(DoseEventModel.dateKeyOf(date))
      .map((m) => m.toEntity())
      .toList();

  @override
  Future<void> save(DoseEvent event) =>
      _local.put(DoseEventModel.fromEntity(event));

  @override
  Future<void> remove({
    required int medicationId,
    required DateTime date,
    required DoseTime time,
  }) =>
      _local.delete(
        DoseEventModel.boxKeyOf(
          medicationId,
          DoseEventModel.dateKeyOf(date),
          time.totalMinutes,
        ),
      );

  @override
  Future<void> removeAllOf(int medicationId) =>
      _local.deleteAllOf(medicationId);
}
