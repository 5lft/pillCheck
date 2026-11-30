import 'package:hive_ce/hive_ce.dart';

import '../../domain/entities/dose_time.dart';
import '../../domain/entities/meal_relation.dart';
import '../../domain/entities/medication.dart';

/// Hive 저장용 모델. 도메인 엔티티와 분리해서 저장 포맷 변경이 도메인에 새지 않게 한다.
///
/// 복용 시각(doseTimes) 하나는 [mealRelation 인덱스, offsetMinutes, fixedTime(없으면 -1)]
/// 3개 정수로 펼쳐서 평평한 int 리스트에 담는다. 수동 TypeAdapter라 가변 길이 중첩 구조보다
/// 다루기 쉽다.
class MedicationModel {
  const MedicationModel({
    required this.id,
    required this.name,
    required this.memo,
    required this.dosePerTake,
    required this.doseTimesFlat,
    required this.weekdays,
    required this.createdAtMillis,
    required this.startDateMillis,
    required this.endDateMillis,
    required this.statusIndex,
  });

  factory MedicationModel.fromEntity(Medication entity) => MedicationModel(
        id: entity.id!,
        name: entity.name,
        memo: entity.memo,
        dosePerTake: entity.dosePerTake ?? '',
        doseTimesFlat: [
          for (final spec in entity.doseTimes) ...[
            spec.mealRelation.index,
            spec.offsetMinutes,
            spec.fixedTime?.totalMinutes ?? -1,
          ],
        ],
        weekdays: entity.weekdays.toList()..sort(),
        createdAtMillis: entity.createdAt.millisecondsSinceEpoch,
        startDateMillis: entity.startDate?.millisecondsSinceEpoch ?? -1,
        endDateMillis: entity.endDate?.millisecondsSinceEpoch ?? -1,
        statusIndex: entity.status.index,
      );

  final int id;
  final String name;
  final String memo;

  /// 비어 있으면 미지정("")
  final String dosePerTake;

  /// 3개씩 끊어 [mealRelation.index, offsetMinutes, fixedTimeMinutes(-1=없음)]
  final List<int> doseTimesFlat;
  final List<int> weekdays;
  final int createdAtMillis;

  /// -1이면 없음
  final int startDateMillis;

  /// -1이면 없음
  final int endDateMillis;
  final int statusIndex;

  Medication toEntity() {
    final doseTimes = <DoseTimeSpec>[];
    for (var i = 0; i + 2 < doseTimesFlat.length; i += 3) {
      final fixedMinutes = doseTimesFlat[i + 2];
      doseTimes.add(
        DoseTimeSpec(
          mealRelation: MealRelation.values[doseTimesFlat[i]],
          offsetMinutes: doseTimesFlat[i + 1],
          fixedTime:
              fixedMinutes < 0 ? null : DoseTime.fromMinutes(fixedMinutes),
        ),
      );
    }

    return Medication(
      id: id,
      name: name,
      memo: memo,
      dosePerTake: dosePerTake.isEmpty ? null : dosePerTake,
      doseTimes: doseTimes,
      weekdays: weekdays.toSet(),
      createdAt: DateTime.fromMillisecondsSinceEpoch(createdAtMillis),
      startDate: startDateMillis < 0
          ? null
          : DateTime.fromMillisecondsSinceEpoch(startDateMillis),
      endDate: endDateMillis < 0
          ? null
          : DateTime.fromMillisecondsSinceEpoch(endDateMillis),
      status: MedicationStatus.values[statusIndex],
    );
  }
}

/// build_runner 없이 쓰는 수동 어댑터.
/// 필드를 추가할 때는 맨 뒤에 붙이고 [_version]을 올린 뒤 read에서 분기한다.
class MedicationModelAdapter extends TypeAdapter<MedicationModel> {
  static const _version = 2;

  @override
  final int typeId = 0;

  @override
  MedicationModel read(BinaryReader reader) {
    reader.readByte(); // version
    return MedicationModel(
      id: reader.readInt(),
      name: reader.readString(),
      memo: reader.readString(),
      dosePerTake: reader.readString(),
      doseTimesFlat: reader.readIntList(),
      weekdays: reader.readIntList(),
      createdAtMillis: reader.readInt(),
      startDateMillis: reader.readInt(),
      endDateMillis: reader.readInt(),
      statusIndex: reader.readInt(),
    );
  }

  @override
  void write(BinaryWriter writer, MedicationModel obj) {
    writer
      ..writeByte(_version)
      ..writeInt(obj.id)
      ..writeString(obj.name)
      ..writeString(obj.memo)
      ..writeString(obj.dosePerTake)
      ..writeIntList(obj.doseTimesFlat)
      ..writeIntList(obj.weekdays)
      ..writeInt(obj.createdAtMillis)
      ..writeInt(obj.startDateMillis)
      ..writeInt(obj.endDateMillis)
      ..writeInt(obj.statusIndex);
  }
}
