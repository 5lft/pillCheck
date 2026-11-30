import '../../domain/entities/dose_time.dart';
import '../../domain/entities/life_schedule.dart';
import '../../domain/repositories/life_schedule_repository.dart';
import '../datasources/life_schedule_local_data_source.dart';

class LifeScheduleRepositoryImpl implements LifeScheduleRepository {
  const LifeScheduleRepositoryImpl(this._local);

  final LifeScheduleLocalDataSource _local;

  @override
  Future<LifeSchedule> get() async {
    final minutes = _local.getMinutes();
    if (minutes == null || minutes.length != 5) return LifeSchedule.defaults;
    return LifeSchedule(
      wakeUp: DoseTime.fromMinutes(minutes[0]),
      breakfast: DoseTime.fromMinutes(minutes[1]),
      lunch: DoseTime.fromMinutes(minutes[2]),
      dinner: DoseTime.fromMinutes(minutes[3]),
      sleep: DoseTime.fromMinutes(minutes[4]),
    );
  }

  @override
  Future<void> save(LifeSchedule schedule) => _local.putMinutes([
        schedule.wakeUp.totalMinutes,
        schedule.breakfast.totalMinutes,
        schedule.lunch.totalMinutes,
        schedule.dinner.totalMinutes,
        schedule.sleep.totalMinutes,
      ]);
}
