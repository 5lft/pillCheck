import '../local/hive_database.dart';
import '../models/dose_event_model.dart';

class DoseEventLocalDataSource {
  const DoseEventLocalDataSource(this._db);

  final HiveDatabase _db;

  List<DoseEventModel> getByDateKey(int dateKey) =>
      _db.doseEvents.values.where((e) => e.dateKey == dateKey).toList();

  Future<void> put(DoseEventModel model) =>
      _db.doseEvents.put(model.boxKey, model);

  Future<void> delete(String boxKey) => _db.doseEvents.delete(boxKey);

  Future<void> deleteAllOf(int medicationId) {
    final keys = _db.doseEvents.toMap().entries
        .where((e) => e.value.medicationId == medicationId)
        .map((e) => e.key)
        .toList();
    return _db.doseEvents.deleteAll(keys);
  }
}
