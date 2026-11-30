import 'package:hive_ce_flutter/hive_flutter.dart';

import '../models/dose_event_model.dart';
import '../models/medication_model.dart';

/// Hive 초기화와 박스 보관. 앱 시작 시 한 번 [open]한다.
class HiveDatabase {
  HiveDatabase._(this.medications, this.doseEvents, this.meta);

  static const _medicationsBox = 'medications';
  static const _doseEventsBox = 'dose_events';
  static const _metaBox = 'meta';
  static const _lastMedicationIdKey = 'last_medication_id';

  final Box<MedicationModel> medications;
  final Box<DoseEventModel> doseEvents;

  /// 생활시간표처럼 박스를 따로 둘 필요 없는 단일 값들을 담는 박스.
  final Box<dynamic> meta;

  static Future<HiveDatabase> open() async {
    await Hive.initFlutter();
    _registerAdapter(MedicationModelAdapter());
    _registerAdapter(DoseEventModelAdapter());

    return HiveDatabase._(
      await Hive.openBox<MedicationModel>(_medicationsBox),
      await Hive.openBox<DoseEventModel>(_doseEventsBox),
      await Hive.openBox<dynamic>(_metaBox),
    );
  }

  static void _registerAdapter<T>(TypeAdapter<T> adapter) {
    if (!Hive.isAdapterRegistered(adapter.typeId)) {
      Hive.registerAdapter<T>(adapter);
    }
  }

  /// 알림 id 계산에 쓰이므로 작은 정수로 순차 발급한다.
  Future<int> nextMedicationId() async {
    final last = meta.get(_lastMedicationIdKey, defaultValue: 0) as int;
    final next = last + 1;
    await meta.put(_lastMedicationIdKey, next);
    return next;
  }
}
