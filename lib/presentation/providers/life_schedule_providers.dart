import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/di/providers.dart';
import '../../domain/entities/life_schedule.dart';

/// 생활시간표 (기상/삼시세끼/취침 기준 시각)
final lifeScheduleProvider =
    AsyncNotifierProvider<LifeScheduleNotifier, LifeSchedule>(
  LifeScheduleNotifier.new,
);

class LifeScheduleNotifier extends AsyncNotifier<LifeSchedule> {
  @override
  Future<LifeSchedule> build() =>
      ref.watch(lifeScheduleRepositoryProvider).get();

  Future<void> save(LifeSchedule schedule) async {
    await ref.read(lifeScheduleRepositoryProvider).save(schedule);
    state = AsyncData(schedule);
  }
}
