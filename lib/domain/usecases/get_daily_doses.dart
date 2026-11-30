import '../entities/date_only.dart';
import '../entities/dose_slot.dart';
import '../repositories/dose_event_repository.dart';
import '../repositories/life_schedule_repository.dart';
import '../repositories/medication_repository.dart';

/// 특정 날짜에 먹어야 하는 약 목록 + 복용 여부.
/// 필요시 복용(mealRelation.asNeeded)은 정해진 시각이 없어 목록에서 제외한다.
class GetDailyDoses {
  const GetDailyDoses(
    this._medicationRepository,
    this._doseEventRepository,
    this._lifeScheduleRepository,
  );

  final MedicationRepository _medicationRepository;
  final DoseEventRepository _doseEventRepository;
  final LifeScheduleRepository _lifeScheduleRepository;

  Future<List<DoseSlot>> call(DateTime date) async {
    final day = date.dateOnly;
    final schedule = await _lifeScheduleRepository.get();
    final medications = await _medicationRepository.getAll();
    final events = await _doseEventRepository.getByDate(day);

    final slots = <DoseSlot>[
      for (final medication in medications)
        if (medication.isScheduledOn(day))
          for (final spec in medication.doseTimes)
            if (spec.resolve(schedule) case final time?)
              DoseSlot(
                medication: medication,
                date: day,
                time: time,
                mealRelation: spec.mealRelation,
                event: events
                    .where(
                      (e) =>
                          e.medicationId == medication.id && e.time == time,
                    )
                    .firstOrNull,
              ),
    ];

    slots.sort((a, b) {
      final byTime = a.time.compareTo(b.time);
      return byTime != 0
          ? byTime
          : a.medication.name.compareTo(b.medication.name);
    });
    return slots;
  }
}
