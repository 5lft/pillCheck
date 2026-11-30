import 'package:hive_ce/hive_ce.dart';

import '../../domain/entities/dose_event.dart';
import '../../domain/entities/dose_time.dart';

class DoseEventModel {
  const DoseEventModel({
    required this.medicationId,
    required this.dateKey,
    required this.timeInMinutes,
    required this.statusIndex,
    required this.confirmedAtMillis,
    required this.snoozeCount,
  });

  factory DoseEventModel.fromEntity(DoseEvent entity) => DoseEventModel(
        medicationId: entity.medicationId,
        dateKey: dateKeyOf(entity.date),
        timeInMinutes: entity.time.totalMinutes,
        statusIndex: entity.status.index,
        confirmedAtMillis: entity.confirmedAt.millisecondsSinceEpoch,
        snoozeCount: entity.snoozeCount,
      );

  final int medicationId;

  /// yyyyMMdd (예: 20261125)
  final int dateKey;
  final int timeInMinutes;
  final int statusIndex;
  final int confirmedAtMillis;
  final int snoozeCount;

  /// Hive 박스 키. 같은 약·날짜·시각은 하나만 존재한다.
  String get boxKey => boxKeyOf(medicationId, dateKey, timeInMinutes);

  static int dateKeyOf(DateTime date) =>
      date.year * 10000 + date.month * 100 + date.day;

  static String boxKeyOf(int medicationId, int dateKey, int timeInMinutes) =>
      '$medicationId-$dateKey-$timeInMinutes';

  DoseEvent toEntity() => DoseEvent(
        medicationId: medicationId,
        date: DateTime(dateKey ~/ 10000, dateKey % 10000 ~/ 100, dateKey % 100),
        time: DoseTime.fromMinutes(timeInMinutes),
        status: DoseEventStatus.values[statusIndex],
        confirmedAt: DateTime.fromMillisecondsSinceEpoch(confirmedAtMillis),
        snoozeCount: snoozeCount,
      );
}

class DoseEventModelAdapter extends TypeAdapter<DoseEventModel> {
  static const _version = 1;

  @override
  final int typeId = 1;

  @override
  DoseEventModel read(BinaryReader reader) {
    reader.readByte(); // version
    return DoseEventModel(
      medicationId: reader.readInt(),
      dateKey: reader.readInt(),
      timeInMinutes: reader.readInt(),
      statusIndex: reader.readInt(),
      confirmedAtMillis: reader.readInt(),
      snoozeCount: reader.readInt(),
    );
  }

  @override
  void write(BinaryWriter writer, DoseEventModel obj) {
    writer
      ..writeByte(_version)
      ..writeInt(obj.medicationId)
      ..writeInt(obj.dateKey)
      ..writeInt(obj.timeInMinutes)
      ..writeInt(obj.statusIndex)
      ..writeInt(obj.confirmedAtMillis)
      ..writeInt(obj.snoozeCount);
  }
}
