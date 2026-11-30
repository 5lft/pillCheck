import '../entities/medication.dart';
import '../repositories/life_schedule_repository.dart';
import '../repositories/medication_repository.dart';

class GetMedications {
  const GetMedications(this._repository, this._lifeScheduleRepository);

  final MedicationRepository _repository;
  final LifeScheduleRepository _lifeScheduleRepository;

  /// 첫 복용 시각 → 이름 순으로 정렬
  Future<List<Medication>> call() async {
    final schedule = await _lifeScheduleRepository.get();
    final list = [...await _repository.getAll()];
    list.sort((a, b) {
      final aTimes = a.resolvedTimes(schedule);
      final bTimes = b.resolvedTimes(schedule);
      final byTime = switch ((aTimes.isEmpty, bTimes.isEmpty)) {
        (true, true) => 0,
        (true, false) => 1,
        (false, true) => -1,
        (false, false) => aTimes.first.compareTo(bTimes.first),
      };
      return byTime != 0 ? byTime : a.name.compareTo(b.name);
    });
    return list;
  }
}
