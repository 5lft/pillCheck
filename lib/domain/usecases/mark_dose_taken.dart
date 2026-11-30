import '../entities/dose_time.dart';
import '../entities/medication.dart';
import '../repositories/medication_repository.dart';
import 'set_dose_status.dart';

/// 알림의 "복용 완료" 버튼 처리. 스낵바에 쓸 약 정보를 돌려준다.
class MarkDoseTaken {
  const MarkDoseTaken(this._medicationRepository, this._setDoseStatus);

  final MedicationRepository _medicationRepository;
  final SetDoseStatus _setDoseStatus;

  /// 기록한 약을 돌려준다. 약이 삭제됐으면 null.
  Future<Medication?> call({
    required int medicationId,
    required DoseTime time,
  }) async {
    final medication = await _medicationRepository.getById(medicationId);
    if (medication == null) return null;

    await _setDoseStatus.markTakenByMedication(
      medicationId: medicationId,
      time: time,
    );
    return medication;
  }
}
