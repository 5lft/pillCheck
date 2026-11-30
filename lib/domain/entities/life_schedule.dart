import 'dose_time.dart';

/// 사용자의 생활 기준 시각 (기상/삼시세끼/취침).
///
/// mealRelation 기반 복용 시각을 계산하는 기준이 된다. 기획서의 ONB-05 "생활시간 등록"에
/// 대응하며, 서버가 생기기 전까지는 기기에 하나만 저장한다.
class LifeSchedule {
  const LifeSchedule({
    this.wakeUp = const DoseTime(7, 0),
    this.breakfast = const DoseTime(8, 0),
    this.lunch = const DoseTime(12, 30),
    this.dinner = const DoseTime(19, 0),
    this.sleep = const DoseTime(23, 0),
  });

  static const defaults = LifeSchedule();

  final DoseTime wakeUp;
  final DoseTime breakfast;
  final DoseTime lunch;
  final DoseTime dinner;
  final DoseTime sleep;

  LifeSchedule copyWith({
    DoseTime? wakeUp,
    DoseTime? breakfast,
    DoseTime? lunch,
    DoseTime? dinner,
    DoseTime? sleep,
  }) {
    return LifeSchedule(
      wakeUp: wakeUp ?? this.wakeUp,
      breakfast: breakfast ?? this.breakfast,
      lunch: lunch ?? this.lunch,
      dinner: dinner ?? this.dinner,
      sleep: sleep ?? this.sleep,
    );
  }
}
