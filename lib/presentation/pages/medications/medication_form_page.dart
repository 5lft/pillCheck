import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme.dart';
import '../../../domain/entities/date_only.dart';
import '../../../domain/entities/dose_time.dart';
import '../../../domain/entities/life_schedule.dart';
import '../../../domain/entities/meal_relation.dart';
import '../../../domain/entities/medication.dart';
import '../../../domain/exceptions/medication_exceptions.dart';
import '../../../domain/usecases/save_medication.dart';
import '../../providers/life_schedule_providers.dart';
import '../../providers/medication_providers.dart';
import '../../widgets/weekday_format.dart';

class MedicationFormPage extends ConsumerStatefulWidget {
  const MedicationFormPage({super.key, this.initial});

  /// null이면 신규 등록
  final Medication? initial;

  static Future<void> open(BuildContext context, {Medication? initial}) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MedicationFormPage(initial: initial),
        fullscreenDialog: initial == null,
      ),
    );
  }

  @override
  ConsumerState<MedicationFormPage> createState() => _MedicationFormPageState();
}

class _MedicationFormPageState extends ConsumerState<MedicationFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _memoController;
  late List<DoseTimeSpec> _doseTimes;
  late Set<int> _weekdays;
  DateTime? _startDate;
  DateTime? _endDate;
  bool _saving = false;

  bool get _isEdit => widget.initial != null;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _nameController = TextEditingController(text: initial?.name);
    _memoController = TextEditingController(text: initial?.memo);
    _doseTimes = [...?initial?.doseTimes];
    if (_doseTimes.isEmpty) {
      _doseTimes = [
        const DoseTimeSpec(mealRelation: MealRelation.afterBreakfast),
      ];
    }
    _weekdays = {...?initial?.weekdays};
    if (_weekdays.isEmpty) _weekdays = {...Medication.allWeekdays};
    _startDate = initial?.startDate;
    _endDate = initial?.endDate;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _memoController.dispose();
    super.dispose();
  }

  Future<void> _addDoseTime(LifeSchedule schedule) async {
    final added = await _editDoseTimeSheet(
      const DoseTimeSpec(mealRelation: MealRelation.afterBreakfast),
      schedule,
    );
    if (added == null || _doseTimes.contains(added)) return;
    setState(() => _doseTimes = [..._doseTimes, added]);
  }

  Future<void> _editDoseTime(DoseTimeSpec current, LifeSchedule schedule) async {
    final edited = await _editDoseTimeSheet(current, schedule);
    if (edited == null) return;
    setState(() {
      _doseTimes = [
        for (final spec in _doseTimes) spec == current ? edited : spec,
      ];
    });
  }

  Future<DoseTimeSpec?> _editDoseTimeSheet(
    DoseTimeSpec spec,
    LifeSchedule schedule,
  ) {
    return showModalBottomSheet<DoseTimeSpec>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _DoseTimeEditorSheet(initial: spec, schedule: schedule),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await ref.read(medicationsProvider.notifier).save(
            Medication(
              id: widget.initial?.id,
              name: _nameController.text,
              memo: _memoController.text,
              doseTimes: _doseTimes,
              weekdays: _weekdays,
              createdAt: widget.initial?.createdAt ?? DateTime.now(),
              startDate: _startDate,
              endDate: _endDate,
              status: widget.initial?.status ?? MedicationStatus.active,
            ),
          );
      if (mounted) Navigator.of(context).pop();
    } on MedicationException catch (e) {
      _showMessage(_messageOf(e));
    } catch (_) {
      _showMessage('저장하지 못했어요. 다시 시도해 주세요.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('약을 삭제할까요?'),
        content: const Text('알림과 복용 기록도 함께 삭제돼요.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('취소'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('삭제'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await ref.read(medicationsProvider.notifier).delete(widget.initial!.id!);
    if (mounted) Navigator.of(context).pop();
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  String _messageOf(MedicationException e) => switch (e) {
        MedicationValidationException(:final error) => switch (error) {
            MedicationValidationError.emptyName => '약 이름을 입력해 주세요.',
            MedicationValidationError.noTimes => '복용 시간을 하나 이상 추가해 주세요.',
            MedicationValidationError.tooManyTimes =>
              '복용 시간은 최대 ${SaveMedication.maxTimesPerMedication}개까지 등록할 수 있어요.',
            MedicationValidationError.noWeekdays => '복용 요일을 하나 이상 선택해 주세요.',
            MedicationValidationError.fixedTimeRequired =>
              '지정 시각을 설정해 주세요.',
          },
        ReminderLimitExceededException(:final limit) =>
          '알림은 최대 $limit개까지 예약할 수 있어요. 복용 시간이나 요일을 줄여 주세요.',
      };

  Future<void> _pickStartDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() {
      _startDate = picked.dateOnly;
      if (_endDate != null && _endDate!.isBefore(_startDate!)) {
        _endDate = _startDate;
      }
    });
  }

  Future<void> _pickEndDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _endDate ?? _startDate ?? DateTime.now(),
      firstDate: _startDate ?? DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() => _endDate = picked.dateOnly);
  }

  void _setWeekdays(Set<int> days) => setState(() => _weekdays = {...days});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = AppPalette.of(context);
    final canAddTime = _doseTimes.length < SaveMedication.maxTimesPerMedication;
    final schedule =
        ref.watch(lifeScheduleProvider).value ?? LifeSchedule.defaults;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: '닫기',
          icon: Icon(
            _isEdit ? Icons.arrow_back_ios_new_rounded : Icons.close_rounded,
            size: 22,
          ),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text(_isEdit ? '약 수정' : '약 추가'),
        actions: [
          if (_isEdit)
            TextButton(
              style: TextButton.styleFrom(foregroundColor: p.danger),
              onPressed: _saving ? null : _delete,
              child: const Text('삭제'),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            _FormCard(
              children: [
                const _FieldLabel('약 이름'),
                TextFormField(
                  controller: _nameController,
                  autofocus: !_isEdit,
                  style: theme.textTheme.titleMedium,
                  decoration: const InputDecoration(
                    hintText: '예: 혈압약',
                    counterText: '',
                  ),
                  maxLength: 30,
                  textInputAction: TextInputAction.next,
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? '약 이름을 입력해 주세요'
                      : null,
                ),
                const SizedBox(height: 20),
                const _FieldLabel('메모', optional: true),
                TextFormField(
                  controller: _memoController,
                  decoration: const InputDecoration(
                    hintText: '예: 1정',
                    counterText: '',
                  ),
                  maxLength: 50,
                ),
              ],
            ),
            const SizedBox(height: 12),
            _FormCard(
              children: [
                _FieldLabel(
                  '복용 시간',
                  trailing:
                      '${_doseTimes.length}/${SaveMedication.maxTimesPerMedication}',
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final spec in _doseTimes)
                      _TimePill(
                        label: spec.resolve(schedule)?.label ?? spec.label(),
                        sublabel: spec.label(),
                        onTap: () => _editDoseTime(spec, schedule),
                        onRemove: _doseTimes.length > 1
                            ? () => setState(
                                  () => _doseTimes = [..._doseTimes]
                                    ..remove(spec),
                                )
                            : null,
                      ),
                    if (canAddTime) _AddTimePill(onTap: () => _addDoseTime(schedule)),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            _FormCard(
              children: [
                _FieldLabel('복용 요일', trailing: formatWeekdays(_weekdays)),
                Row(
                  children: [
                    for (var day = 1; day <= 7; day++) ...[
                      if (day > 1) const SizedBox(width: 6),
                      Expanded(
                        child: _DayToggle(
                          label: weekdayLabels[day - 1],
                          selected: _weekdays.contains(day),
                          onTap: () => setState(() {
                            _weekdays = {..._weekdays};
                            _weekdays.contains(day)
                                ? _weekdays.remove(day)
                                : _weekdays.add(day);
                          }),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    _PresetChip(
                      label: '매일',
                      selected: _weekdays.length == 7,
                      onTap: () => _setWeekdays(Medication.allWeekdays),
                    ),
                    const SizedBox(width: 6),
                    _PresetChip(
                      label: '평일',
                      selected: formatWeekdays(_weekdays) == '평일',
                      onTap: () => _setWeekdays({1, 2, 3, 4, 5}),
                    ),
                    const SizedBox(width: 6),
                    _PresetChip(
                      label: '주말',
                      selected: formatWeekdays(_weekdays) == '주말',
                      onTap: () => _setWeekdays({6, 7}),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            _FormCard(
              children: [
                const _FieldLabel('복용 기간', optional: true),
                Row(
                  children: [
                    Expanded(
                      child: _DateField(
                        label: '시작일',
                        value: _startDate,
                        placeholder: '등록일부터',
                        onTap: _pickStartDate,
                        onClear: _startDate == null
                            ? null
                            : () => setState(() => _startDate = null),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _DateField(
                        label: '종료일',
                        value: _endDate,
                        placeholder: '무기한',
                        onTap: _pickEndDate,
                        onClear: _endDate == null
                            ? null
                            : () => setState(() => _endDate = null),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 4, top: 1),
                  child: Icon(
                    Icons.notifications_active_rounded,
                    size: 16,
                    color: p.textTertiary,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '생활시간 설정을 기준으로 알림 시각을 계산해요. 필요할 때 먹는 '
                    '약은 알림 없이 기록만 할 수 있어요.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: p.textTertiary,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(56),
            ),
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(_isEdit ? '저장하기' : '추가하기'),
          ),
        ),
      ),
    );
  }
}

/// 복용 시간 하나를 편집하는 바텀시트: 생활 기준(mealRelation) 선택 + 기준 시각 수정
/// + 오프셋(전/후 토글 + 10분 단위) 조절, "지정 시각"을 고르면 시:분을 직접 입력,
/// "필요할 때"는 시각 없음.
class _DoseTimeEditorSheet extends ConsumerStatefulWidget {
  const _DoseTimeEditorSheet({required this.initial, required this.schedule});

  final DoseTimeSpec initial;

  /// 초기값. 기준 시각을 수정하면 이후로는 [lifeScheduleProvider]의 최신 값을 쓴다.
  final LifeSchedule schedule;

  @override
  ConsumerState<_DoseTimeEditorSheet> createState() =>
      _DoseTimeEditorSheetState();
}

class _DoseTimeEditorSheetState extends ConsumerState<_DoseTimeEditorSheet> {
  static const _step = 10;

  late MealRelation _mealRelation;
  late int _offsetMagnitude;
  late bool _after;
  late DoseTime _fixedTime;
  late final TextEditingController _offsetController;

  @override
  void initState() {
    super.initState();
    _mealRelation = widget.initial.mealRelation;
    _after = widget.initial.offsetMinutes >= 0;
    _offsetMagnitude = widget.initial.offsetMinutes.abs();
    _fixedTime = widget.initial.fixedTime ?? const DoseTime(8, 0);
    _offsetController =
        TextEditingController(text: _offsetMagnitude.toString());
  }

  @override
  void dispose() {
    _offsetController.dispose();
    super.dispose();
  }

  int get _offsetMinutes => _after ? _offsetMagnitude : -_offsetMagnitude;

  /// 프로그램적으로 [_offsetController]의 텍스트를 바꾸는 동안 true로 세팅해,
  /// 그 변경이 [_onMagnitudeTextChanged]로 다시 들어와 같은 값을 또 적용하는
  /// (표시값과 실제 적용값이 한 타이밍 어긋나는) 걸 막는다.
  bool _syncingController = false;

  /// +/- 버튼 전용: 현재 값에서 [_step]만큼 움직인다.
  void _stepMagnitude(int delta) => _setMagnitude(_offsetMagnitude + delta);

  void _setMagnitude(int value) {
    final clamped = value.clamp(0, 180);
    setState(() => _offsetMagnitude = clamped);
    final text = clamped.toString();
    if (_offsetController.text != text) {
      _syncingController = true;
      _offsetController.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
      _syncingController = false;
    }
  }

  void _onMagnitudeTextChanged(String text) {
    if (_syncingController) return;
    final value = int.tryParse(text.trim());
    if (value == null) return;
    setState(() => _offsetMagnitude = value.clamp(0, 180));
  }

  Future<void> _pickFixedTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _fixedTime.hour, minute: _fixedTime.minute),
    );
    if (picked != null) {
      setState(() => _fixedTime = DoseTime(picked.hour, picked.minute));
    }
  }

  /// 드롭다운에 보여줄 라벨. 생활시간표 기준이 있으면 현재 설정된 시각을 덧붙인다.
  /// 예: "아침 식전 (08:00)"
  String _relationLabel(MealRelation relation, LifeSchedule schedule) {
    final base = relation.baseTimeOf(schedule);
    return base == null ? relation.label : '${relation.label} (${base.label})';
  }

  DoseTimeSpec _specFor(int offsetMinutes) => DoseTimeSpec(
        mealRelation: _mealRelation,
        offsetMinutes: _mealRelation.hasLifeScheduleBase ? offsetMinutes : 0,
        fixedTime: _mealRelation == MealRelation.fixedTime ? _fixedTime : null,
      );

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final schedule =
        ref.watch(lifeScheduleProvider).value ?? widget.schedule;
    final spec = _specFor(_offsetMinutes);
    final resolved = spec.resolve(schedule);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '복용 시간',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<MealRelation>(
            initialValue: _mealRelation,
            decoration: const InputDecoration(labelText: '기준'),
            items: [
              for (final relation in MealRelation.values)
                DropdownMenuItem(
                  value: relation,
                  child: Text(_relationLabel(relation, schedule)),
                ),
            ],
            onChanged: (value) {
              if (value == null) return;
              setState(() => _mealRelation = value);
            },
          ),
          if (_mealRelation.hasLifeScheduleBase) ...[
            const SizedBox(height: 20),
            const _FieldLabel('오프셋'),
            Row(
              children: [
                IconButton(
                  onPressed: () => _stepMagnitude(-_step),
                  icon: const Icon(Icons.remove_circle_outline_rounded),
                ),
                SizedBox(
                  width: 56,
                  child: TextField(
                    controller: _offsetController,
                    textAlign: TextAlign.center,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      isDense: true,
                      contentPadding:
                          EdgeInsets.symmetric(vertical: 12, horizontal: 4),
                      border: OutlineInputBorder(),
                    ),
                    onChanged: _onMagnitudeTextChanged,
                    onSubmitted: (_) => _setMagnitude(_offsetMagnitude),
                  ),
                ),
                const SizedBox(width: 6),
                const Text('분'),
                IconButton(
                  onPressed: () => _stepMagnitude(_step),
                  icon: const Icon(Icons.add_circle_outline_rounded),
                ),
                const SizedBox(width: 12),
                _TogglePair(
                  leftLabel: '전',
                  rightLabel: '후',
                  selectedRight: _after,
                  onChanged: (after) => setState(() => _after = after),
                ),
              ],
            ),
          ],
          if (_mealRelation == MealRelation.fixedTime) ...[
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: _pickFixedTime,
              child: Text(_fixedTime.label),
            ),
          ],
          const SizedBox(height: 24),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
            decoration: BoxDecoration(
              color: p.accentSoft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Icon(
                  resolved == null
                      ? Icons.edit_note_rounded
                      : Icons.notifications_active_rounded,
                  color: p.accent,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    resolved == null ? '알림 없이 기록만 해요' : '알림 시각 ${resolved.label}',
                    style: TextStyle(
                      color: p.accent,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            onPressed: () => Navigator.of(context).pop(spec),
            child: const Text('완료'),
          ),
        ],
      ),
    );
  }
}

class _TogglePair extends StatelessWidget {
  const _TogglePair({
    required this.leftLabel,
    required this.rightLabel,
    required this.selectedRight,
    required this.onChanged,
  });

  final String leftLabel;
  final String rightLabel;
  final bool selectedRight;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    Widget segment(String label, bool selected, VoidCallback onTap) {
      return GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? p.accent : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : p.textSecondary,
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: p.fill,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          segment(leftLabel, !selectedRight, () => onChanged(false)),
          segment(rightLabel, selectedRight, () => onChanged(true)),
        ],
      ),
    );
  }
}

class _FormCard extends StatelessWidget {
  const _FormCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text, {this.trailing, this.optional = false});

  final String text;
  final String? trailing;
  final bool optional;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Text(
            text,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: p.textPrimary,
              letterSpacing: -0.2,
            ),
          ),
          if (optional) ...[
            const SizedBox(width: 6),
            Text('선택', style: TextStyle(fontSize: 13, color: p.textTertiary)),
          ],
          const Spacer(),
          if (trailing != null)
            Text(
              trailing!,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: p.accent,
              ),
            ),
        ],
      ),
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.value,
    required this.placeholder,
    required this.onTap,
    this.onClear,
  });

  final String label;
  final DateTime? value;
  final String placeholder;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Material(
      color: p.fill,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(fontSize: 12, color: p.textTertiary),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      value == null
                          ? placeholder
                          : '${value!.year}.${value!.month.toString().padLeft(2, '0')}.${value!.day.toString().padLeft(2, '0')}',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: value == null ? p.textTertiary : p.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              if (onClear != null)
                Semantics(
                  button: true,
                  label: '$label 지우기',
                  child: GestureDetector(
                    onTap: onClear,
                    child: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: p.textTertiary,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TimePill extends StatelessWidget {
  const _TimePill({
    required this.label,
    required this.sublabel,
    required this.onTap,
    this.onRemove,
  });

  final String label;
  final String sublabel;
  final VoidCallback onTap;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Material(
      color: p.accentSoft,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.fromLTRB(14, 10, onRemove == null ? 14 : 8, 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: p.accent,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  if (sublabel != label)
                    Text(
                      sublabel,
                      style: TextStyle(fontSize: 11, color: p.accent.withValues(alpha: 0.75)),
                    ),
                ],
              ),
              if (onRemove != null) ...[
                const SizedBox(width: 4),
                Semantics(
                  button: true,
                  label: '$label 삭제',
                  child: GestureDetector(
                    onTap: onRemove,
                    child: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: p.accent.withValues(alpha: 0.6),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _AddTimePill extends StatelessWidget {
  const _AddTimePill({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Material(
      color: p.fill,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 14, 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.add_rounded, size: 18, color: p.textSecondary),
              const SizedBox(width: 4),
              Text(
                '시간 추가',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: p.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DayToggle extends StatelessWidget {
  const _DayToggle({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? p.accent : p.fill,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : p.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _PresetChip extends StatelessWidget {
  const _PresetChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? p.textPrimary : Colors.transparent,
          borderRadius: BorderRadius.circular(100),
          border: Border.all(color: selected ? p.textPrimary : p.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: selected ? p.card : p.textSecondary,
          ),
        ),
      ),
    );
  }
}
