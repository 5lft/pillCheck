import '../local/hive_database.dart';

/// 생활시간표를 기기에 하나만 저장한다. [wakeUp, breakfast, lunch, dinner, sleep]
/// 순서의 분(minute) 값 5개.
class LifeScheduleLocalDataSource {
  const LifeScheduleLocalDataSource(this._db);

  final HiveDatabase _db;

  static const _key = 'life_schedule_minutes';

  List<int>? getMinutes() {
    final stored = _db.meta.get(_key);
    if (stored is! List) return null;
    return stored.cast<int>();
  }

  Future<void> putMinutes(List<int> minutes) => _db.meta.put(_key, minutes);
}
