import 'dose_event.dart';
import 'dose_status.dart';
import 'dose_time.dart';
import 'medication.dart';
import 'meal_relation.dart';

/// 특정 날짜의 "이 약을 이 시각에 먹어야 함" 한 칸 + 기록.
///
/// 기획서의 DoseSlot(여러 약을 한 시각으로 묶는 단위)과 DoseEvent(날짜별 실제 회차)를
/// 한 번에 들고 있는 로컬 전용 뷰 모델이다. 여러 약을 하나의 알림/확인 단위로 묶는 쪽은
/// 서버의 EscalationPolicy가 있어야 의미가 있어서 12월 서버 작업으로 미뤄 두었고(약마다
/// 개별 알림은 그대로 유지), 같은 시각에 먹는 약들을 화면에서 묶어 보여주는 쪽은
/// [GetDailyDoses]가 time 기준으로 정렬해 처리한다.
class DoseSlot {
  const DoseSlot({
    required this.medication,
    required this.date,
    required this.time,
    required this.mealRelation,
    this.event,
  });

  final Medication medication;
  final DateTime date;
  final DoseTime time;
  final MealRelation mealRelation;
  final DoseEvent? event;

  DateTime get scheduledAt => time.on(date);

  bool get isTaken => event?.status == DoseEventStatus.taken;
  bool get isMissed => event?.status == DoseEventStatus.missed;
  bool get isSnoozed => event?.status == DoseEventStatus.snoozed;

  /// 6단계 표시 상태. 레코드가 없으면 예정 시각 전/후로 scheduled·unconfirmed를
  /// 계산하고, 그 외에는 레코드를 그대로 따른다. 예정 시각이 지나도 자동으로
  /// missed가 되지는 않는다.
  DoseStatus resolveStatus(DateTime now) {
    switch (event?.status) {
      case DoseEventStatus.taken:
        return DoseStatus.taken;
      case DoseEventStatus.missed:
        return DoseStatus.missed;
      case DoseEventStatus.snoozed:
        return DoseStatus.snoozed;
      case null:
        return scheduledAt.isAfter(now)
            ? DoseStatus.scheduled
            : DoseStatus.unconfirmed;
    }
  }
}
