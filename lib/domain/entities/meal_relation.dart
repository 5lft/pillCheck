import 'dose_time.dart';
import 'life_schedule.dart';

/// 복용 시각을 정하는 생활 기준.
///
/// 기획서의 mealRelation 개념: 서버가 생기기 전까지는 [LifeSchedule]의 기준 시각 +
/// 오프셋으로 실제 알림 시각을 로컬에서 계산한다.
enum MealRelation {
  /// 기상 직후
  wakeUp,
  beforeBreakfast,
  afterBreakfast,
  beforeLunch,
  afterLunch,
  beforeDinner,
  afterDinner,

  /// 취침 전
  beforeSleep,

  /// 필요시 복용 (정해진 시각이 없어 알림을 예약하지 않음)
  asNeeded,

  /// 생활 기준과 무관하게 직접 지정한 시각
  fixedTime,
}

extension MealRelationLabel on MealRelation {
  String get label => switch (this) {
        MealRelation.wakeUp => '기상 직후',
        MealRelation.beforeBreakfast => '아침 식전',
        MealRelation.afterBreakfast => '아침 식후',
        MealRelation.beforeLunch => '점심 식전',
        MealRelation.afterLunch => '점심 식후',
        MealRelation.beforeDinner => '저녁 식전',
        MealRelation.afterDinner => '저녁 식후',
        MealRelation.beforeSleep => '취침 전',
        MealRelation.asNeeded => '필요할 때',
        MealRelation.fixedTime => '지정 시각',
      };

  /// 생활시간표 기준 시각이 있는지 (asNeeded/fixedTime은 없음)
  bool get hasLifeScheduleBase =>
      this != MealRelation.asNeeded && this != MealRelation.fixedTime;

  /// 이 기준이 생활시간표에서 가리키는 시각. [hasLifeScheduleBase]가 false면 null.
  DoseTime? baseTimeOf(LifeSchedule schedule) => switch (this) {
        MealRelation.wakeUp => schedule.wakeUp,
        MealRelation.beforeBreakfast ||
        MealRelation.afterBreakfast =>
          schedule.breakfast,
        MealRelation.beforeLunch || MealRelation.afterLunch => schedule.lunch,
        MealRelation.beforeDinner || MealRelation.afterDinner => schedule.dinner,
        MealRelation.beforeSleep => schedule.sleep,
        MealRelation.asNeeded || MealRelation.fixedTime => null,
      };

  /// 이 기준의 생활시간표 기준 시각을 바꾼 새 [LifeSchedule]. [hasLifeScheduleBase]가
  /// false면 원본을 그대로 돌려준다.
  LifeSchedule applyBaseTime(LifeSchedule schedule, DoseTime time) =>
      switch (this) {
        MealRelation.wakeUp => schedule.copyWith(wakeUp: time),
        MealRelation.beforeBreakfast ||
        MealRelation.afterBreakfast =>
          schedule.copyWith(breakfast: time),
        MealRelation.beforeLunch ||
        MealRelation.afterLunch =>
          schedule.copyWith(lunch: time),
        MealRelation.beforeDinner ||
        MealRelation.afterDinner =>
          schedule.copyWith(dinner: time),
        MealRelation.beforeSleep => schedule.copyWith(sleep: time),
        MealRelation.asNeeded || MealRelation.fixedTime => schedule,
      };
}

/// 복용 한 시각의 기준(mealRelation) + 오프셋(분) + (지정 시각일 때의) 고정 시각.
class DoseTimeSpec {
  const DoseTimeSpec({
    required this.mealRelation,
    this.offsetMinutes = 0,
    this.fixedTime,
  });

  final MealRelation mealRelation;

  /// 기준 시각 대비 오프셋(분). 식전은 보통 음수, 식후는 보통 양수.
  final int offsetMinutes;

  /// mealRelation이 [MealRelation.fixedTime]일 때만 쓰는 고정 시각.
  final DoseTime? fixedTime;

  /// 실제 알림 시각. 필요시 복용([MealRelation.asNeeded])은 null(알림 없음).
  DoseTime? resolve(LifeSchedule schedule) {
    switch (mealRelation) {
      case MealRelation.fixedTime:
        return fixedTime;
      case MealRelation.asNeeded:
        return null;
      case MealRelation.wakeUp:
        return _offset(schedule.wakeUp);
      case MealRelation.beforeBreakfast:
      case MealRelation.afterBreakfast:
        return _offset(schedule.breakfast);
      case MealRelation.beforeLunch:
      case MealRelation.afterLunch:
        return _offset(schedule.lunch);
      case MealRelation.beforeDinner:
      case MealRelation.afterDinner:
        return _offset(schedule.dinner);
      case MealRelation.beforeSleep:
        return _offset(schedule.sleep);
    }
  }

  DoseTime _offset(DoseTime base) {
    final minutes = (base.totalMinutes + offsetMinutes) % 1440;
    return DoseTime.fromMinutes(minutes < 0 ? minutes + 1440 : minutes);
  }

  /// 사람이 읽는 라벨. 예: "아침 식후 30분", "기상 직후", "지정 시각 08:00"
  String label() {
    if (mealRelation == MealRelation.fixedTime) {
      return '${mealRelation.label} ${fixedTime?.label ?? ''}'.trim();
    }
    if (mealRelation == MealRelation.asNeeded || offsetMinutes == 0) {
      return mealRelation.label;
    }
    final abs = offsetMinutes.abs();
    return offsetMinutes > 0
        ? '${mealRelation.label} $abs분 후'
        : '${mealRelation.label} $abs분 전';
  }

  DoseTimeSpec copyWith({
    MealRelation? mealRelation,
    int? offsetMinutes,
    DoseTime? fixedTime,
  }) {
    return DoseTimeSpec(
      mealRelation: mealRelation ?? this.mealRelation,
      offsetMinutes: offsetMinutes ?? this.offsetMinutes,
      fixedTime: fixedTime ?? this.fixedTime,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is DoseTimeSpec &&
      other.mealRelation == mealRelation &&
      other.offsetMinutes == offsetMinutes &&
      other.fixedTime == fixedTime;

  @override
  int get hashCode => Object.hash(mealRelation, offsetMinutes, fixedTime);
}
