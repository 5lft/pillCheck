import '../entities/dose_event.dart';
import '../entities/dose_slot.dart';
import '../entities/dose_time.dart';
import '../repositories/dose_event_repository.dart';

/// 복약 회차의 상태를 기록/해제한다. 알림의 "복용 완료" 버튼과 오늘/기록 화면의
/// 체크가 모두 이걸 거친다.
class SetDoseStatus {
  const SetDoseStatus(this._repository, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final DoseEventRepository _repository;
  final DateTime Function() _clock;

  /// 복용 체크 / 체크 해제 (멱등)
  Future<void> toggleTaken(DoseSlot slot) =>
      slot.isTaken ? clear(slot) : markTaken(slot);

  Future<void> markTaken(DoseSlot slot) =>
      _save(slot, DoseEventStatus.taken);

  Future<void> markMissed(DoseSlot slot) =>
      _save(slot, DoseEventStatus.missed);

  Future<void> snooze(DoseSlot slot) => _save(
        slot,
        DoseEventStatus.snoozed,
        snoozeCount: (slot.event?.snoozeCount ?? 0) + 1,
      );

  Future<void> clear(DoseSlot slot) => _repository.remove(
        medicationId: slot.medication.id!,
        date: slot.date,
        time: slot.time,
      );

  /// 알림의 "복용 완료" 버튼 처리용. 약 id·시각만으로 기록한다.
  Future<void> markTakenByMedication({
    required int medicationId,
    required DoseTime time,
  }) {
    final now = _clock();
    return _repository.save(
      DoseEvent(
        medicationId: medicationId,
        date: now.dateOnlyForDoseEvent,
        time: time,
        status: DoseEventStatus.taken,
        confirmedAt: now,
      ),
    );
  }

  Future<void> _save(
    DoseSlot slot,
    DoseEventStatus status, {
    int snoozeCount = 0,
  }) {
    return _repository.save(
      DoseEvent(
        medicationId: slot.medication.id!,
        date: slot.date,
        time: slot.time,
        status: status,
        confirmedAt: _clock(),
        snoozeCount: snoozeCount,
      ),
    );
  }
}

extension on DateTime {
  DateTime get dateOnlyForDoseEvent => DateTime(year, month, day);
}
