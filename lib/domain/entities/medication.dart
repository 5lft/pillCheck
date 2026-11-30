import 'date_only.dart';
import 'dose_time.dart';
import 'life_schedule.dart';
import 'meal_relation.dart';

/// 처방 상태. 기획서 "8. 데이터 모델"의 status에 대응.
enum MedicationStatus { active, ended, stopped }

/// 복용 중인 약 한 가지
class Medication {
  const Medication({
    this.id,
    required this.name,
    this.memo = '',
    this.dosePerTake,
    required this.doseTimes,
    required this.weekdays,
    required this.createdAt,
    this.startDate,
    this.endDate,
    this.status = MedicationStatus.active,
  });

  /// 저장 전에는 null
  final int? id;
  final String name;

  /// 예: "1정"
  final String memo;

  /// 1회 복용량. 예: "1정"
  final String? dosePerTake;

  /// 복용 시각들 (생활 기준 + 오프셋, 또는 지정 시각). 정렬 순서는 보장하지 않음 —
  /// 실제 알림 시각은 [resolvedTimes]로 계산한다.
  final List<DoseTimeSpec> doseTimes;

  /// 복용 요일. DateTime.monday(1) ~ DateTime.sunday(7)
  final Set<int> weekdays;

  final DateTime createdAt;

  /// 복용 시작일. null이면 [createdAt]부터.
  final DateTime? startDate;

  /// 복용 종료(예정)일. null이면 무기한.
  final DateTime? endDate;

  final MedicationStatus status;

  static const allWeekdays = {1, 2, 3, 4, 5, 6, 7};

  bool get isEveryDay => weekdays.length == 7;

  bool get hasAsNeededDose =>
      doseTimes.any((d) => d.mealRelation == MealRelation.asNeeded);

  /// 생활시간표를 기준으로 실제 알림 시각들을 계산한다. 필요시 복용은 제외된다.
  List<DoseTime> resolvedTimes(LifeSchedule schedule) {
    final times = doseTimes
        .map((spec) => spec.resolve(schedule))
        .whereType<DoseTime>()
        .toSet()
        .toList();
    times.sort();
    return times;
  }

  /// 해당 날짜에 복용해야 하는 약인지.
  bool isScheduledOn(DateTime date) {
    if (status != MedicationStatus.active) return false;
    final day = date.dateOnly;
    if (!weekdays.contains(date.weekday)) return false;
    if (day.isBefore(createdAt.dateOnly)) return false;
    final start = startDate?.dateOnly;
    if (start != null && day.isBefore(start)) return false;
    final end = endDate?.dateOnly;
    if (end != null && day.isAfter(end)) return false;
    return true;
  }

  /// 이 약을 위해 예약해야 하는 반복 알림 개수.
  /// 매일이면 시각당 1개(daily), 아니면 시각 × 요일 수(weekly).
  int requiredReminderCount(LifeSchedule schedule) =>
      resolvedTimes(schedule).length * (isEveryDay ? 1 : weekdays.length);

  Medication copyWith({
    int? id,
    String? name,
    String? memo,
    String? dosePerTake,
    List<DoseTimeSpec>? doseTimes,
    Set<int>? weekdays,
    DateTime? createdAt,
    DateTime? startDate,
    DateTime? endDate,
    MedicationStatus? status,
  }) {
    return Medication(
      id: id ?? this.id,
      name: name ?? this.name,
      memo: memo ?? this.memo,
      dosePerTake: dosePerTake ?? this.dosePerTake,
      doseTimes: doseTimes ?? this.doseTimes,
      weekdays: weekdays ?? this.weekdays,
      createdAt: createdAt ?? this.createdAt,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      status: status ?? this.status,
    );
  }
}
