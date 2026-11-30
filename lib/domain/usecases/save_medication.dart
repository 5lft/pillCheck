import '../entities/life_schedule.dart';
import '../entities/meal_relation.dart';
import '../entities/medication.dart';
import '../exceptions/medication_exceptions.dart';
import '../repositories/life_schedule_repository.dart';
import '../repositories/medication_repository.dart';
import '../services/reminder_scheduler.dart';

class SaveMedication {
  const SaveMedication(
    this._repository,
    this._lifeScheduleRepository,
    this._scheduler,
  );

  final MedicationRepository _repository;
  final LifeScheduleRepository _lifeScheduleRepository;
  final ReminderScheduler _scheduler;

  /// 한 약에 등록 가능한 최대 복용 시각 수 (알림 id 체계상 9 이하)
  static const maxTimesPerMedication = 6;

  Future<Medication> call(Medication input) async {
    final medication = input.copyWith(
      name: input.name.trim(),
      memo: input.memo.trim(),
    );
    _validate(medication);

    final schedule = await _lifeScheduleRepository.get();
    await _ensureReminderCapacity(medication, schedule);

    final saved = await _repository.save(medication);
    await _scheduler.requestPermission();
    await _scheduler.schedule(saved, schedule);
    return saved;
  }

  void _validate(Medication m) {
    if (m.name.isEmpty) {
      throw const MedicationValidationException(
        MedicationValidationError.emptyName,
      );
    }
    if (m.doseTimes.isEmpty) {
      throw const MedicationValidationException(
        MedicationValidationError.noTimes,
      );
    }
    if (m.doseTimes.length > maxTimesPerMedication) {
      throw const MedicationValidationException(
        MedicationValidationError.tooManyTimes,
      );
    }
    if (m.weekdays.isEmpty) {
      throw const MedicationValidationException(
        MedicationValidationError.noWeekdays,
      );
    }
    for (final spec in m.doseTimes) {
      if (spec.mealRelation == MealRelation.fixedTime &&
          spec.fixedTime == null) {
        throw const MedicationValidationException(
          MedicationValidationError.fixedTimeRequired,
        );
      }
    }
  }

  Future<void> _ensureReminderCapacity(
    Medication m,
    LifeSchedule schedule,
  ) async {
    final others = (await _repository.getAll()).where((e) => e.id != m.id);
    final total = others.fold<int>(
          0,
          (sum, e) => sum + e.requiredReminderCount(schedule),
        ) +
        m.requiredReminderCount(schedule);
    if (total > _scheduler.maxPendingReminders) {
      throw ReminderLimitExceededException(
        requiredCount: total,
        limit: _scheduler.maxPendingReminders,
      );
    }
  }
}
