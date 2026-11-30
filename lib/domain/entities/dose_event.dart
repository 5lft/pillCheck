import 'dose_time.dart';

/// 명시적으로 기록된 상태만 있다. [DoseStatus.scheduled]/[DoseStatus.unconfirmed]는
/// 레코드가 없을 때 계산되는 상태라 여기 포함하지 않는다.
enum DoseEventStatus { taken, missed, snoozed }

/// 특정 약·날짜·시각(회차)의 사용자 기록.
///
/// 기획서의 DoseEvent에 대응. 서버가 생기기 전까지는 레코드가 "없음" 자체가
/// SCHEDULED/UNCONFIRMED를 뜻하고, 사용자가 명시적으로 액션해야만(복용완료/안먹음/미루기)
/// 레코드가 생긴다.
class DoseEvent {
  const DoseEvent({
    required this.medicationId,
    required this.date,
    required this.time,
    required this.status,
    required this.confirmedAt,
    this.snoozeCount = 0,
  });

  final int medicationId;

  /// 복용 예정일 (날짜만 의미 있음)
  final DateTime date;

  /// 복용 예정 시각
  final DoseTime time;

  final DoseEventStatus status;

  /// 이 상태로 기록된 시각
  final DateTime confirmedAt;

  /// 미룬 횟수
  final int snoozeCount;

  DoseEvent copyWith({
    DoseEventStatus? status,
    DateTime? confirmedAt,
    int? snoozeCount,
  }) {
    return DoseEvent(
      medicationId: medicationId,
      date: date,
      time: time,
      status: status ?? this.status,
      confirmedAt: confirmedAt ?? this.confirmedAt,
      snoozeCount: snoozeCount ?? this.snoozeCount,
    );
  }
}
