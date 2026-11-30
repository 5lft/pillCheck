import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/datasources/dose_event_local_data_source.dart';
import '../../data/datasources/life_schedule_local_data_source.dart';
import '../../data/datasources/medication_local_data_source.dart';
import '../../data/local/hive_database.dart';
import '../../data/repositories/dose_event_repository_impl.dart';
import '../../data/repositories/life_schedule_repository_impl.dart';
import '../../data/repositories/medication_repository_impl.dart';
import '../../domain/repositories/dose_event_repository.dart';
import '../../domain/repositories/life_schedule_repository.dart';
import '../../domain/repositories/medication_repository.dart';
import '../../domain/services/reminder_scheduler.dart';
import '../../domain/usecases/delete_medication.dart';
import '../../domain/usecases/get_adherence_summary.dart';
import '../../domain/usecases/get_daily_doses.dart';
import '../../domain/usecases/get_medications.dart';
import '../../domain/usecases/mark_dose_taken.dart';
import '../../domain/usecases/save_medication.dart';
import '../../domain/usecases/set_dose_status.dart';

// 조립(Composition root). presentation은 여기서 use case만 꺼내 쓰고
// data 계층 구현체는 직접 알지 못한다.

// ── 비동기 초기화가 필요한 인프라: bootstrap에서 override ──
final hiveDatabaseProvider = Provider<HiveDatabase>(
  (ref) => throw UnimplementedError('bootstrap에서 override 해야 합니다'),
);

final reminderSchedulerProvider = Provider<ReminderScheduler>(
  (ref) => throw UnimplementedError('bootstrap에서 override 해야 합니다'),
);

// ── Repositories ──
final medicationRepositoryProvider = Provider<MedicationRepository>(
  (ref) => MedicationRepositoryImpl(
    MedicationLocalDataSource(ref.watch(hiveDatabaseProvider)),
  ),
);

final doseEventRepositoryProvider = Provider<DoseEventRepository>(
  (ref) => DoseEventRepositoryImpl(
    DoseEventLocalDataSource(ref.watch(hiveDatabaseProvider)),
  ),
);

final lifeScheduleRepositoryProvider = Provider<LifeScheduleRepository>(
  (ref) => LifeScheduleRepositoryImpl(
    LifeScheduleLocalDataSource(ref.watch(hiveDatabaseProvider)),
  ),
);

// ── Use cases ──
final getMedicationsProvider = Provider(
  (ref) => GetMedications(
    ref.watch(medicationRepositoryProvider),
    ref.watch(lifeScheduleRepositoryProvider),
  ),
);

final saveMedicationProvider = Provider(
  (ref) => SaveMedication(
    ref.watch(medicationRepositoryProvider),
    ref.watch(lifeScheduleRepositoryProvider),
    ref.watch(reminderSchedulerProvider),
  ),
);

final deleteMedicationProvider = Provider(
  (ref) => DeleteMedication(
    ref.watch(medicationRepositoryProvider),
    ref.watch(doseEventRepositoryProvider),
    ref.watch(reminderSchedulerProvider),
  ),
);

final getDailyDosesProvider = Provider(
  (ref) => GetDailyDoses(
    ref.watch(medicationRepositoryProvider),
    ref.watch(doseEventRepositoryProvider),
    ref.watch(lifeScheduleRepositoryProvider),
  ),
);

final setDoseStatusProvider = Provider(
  (ref) => SetDoseStatus(ref.watch(doseEventRepositoryProvider)),
);

final markDoseTakenProvider = Provider(
  (ref) => MarkDoseTaken(
    ref.watch(medicationRepositoryProvider),
    ref.watch(setDoseStatusProvider),
  ),
);

final getAdherenceSummaryProvider = Provider(
  (ref) => GetAdherenceSummary(ref.watch(getDailyDosesProvider)),
);
