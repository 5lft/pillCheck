import '../entities/life_schedule.dart';

abstract interface class LifeScheduleRepository {
  /// 저장된 값이 없으면 [LifeSchedule.defaults]를 돌려준다.
  Future<LifeSchedule> get();

  Future<void> save(LifeSchedule schedule);
}
