import '../repositories/dose_event_repository.dart';
import '../repositories/medication_repository.dart';
import '../services/reminder_scheduler.dart';

class DeleteMedication {
  const DeleteMedication(
    this._medicationRepository,
    this._doseEventRepository,
    this._scheduler,
  );

  final MedicationRepository _medicationRepository;
  final DoseEventRepository _doseEventRepository;
  final ReminderScheduler _scheduler;

  Future<void> call(int medicationId) async {
    await _scheduler.cancel(medicationId);
    await _doseEventRepository.removeAllOf(medicationId);
    await _medicationRepository.delete(medicationId);
  }
}
