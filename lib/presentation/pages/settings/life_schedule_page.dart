import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme.dart';
import '../../../domain/entities/dose_time.dart';
import '../../../domain/entities/life_schedule.dart';
import '../../providers/life_schedule_providers.dart';
import '../../providers/medication_providers.dart';

/// ONB-05 "생활시간 등록"의 로컬 버전. 기상/삼시세끼/취침 기준 시각을 설정하면
/// "아침 식후 30분" 같은 복용 시각이 실제 알림 시각으로 계산된다.
class LifeSchedulePage extends ConsumerStatefulWidget {
  const LifeSchedulePage({super.key});

  static Future<void> open(BuildContext context) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const LifeSchedulePage()),
    );
  }

  @override
  ConsumerState<LifeSchedulePage> createState() => _LifeSchedulePageState();
}

class _LifeSchedulePageState extends ConsumerState<LifeSchedulePage> {
  LifeSchedule? _draft;
  bool _saving = false;

  Future<void> _pick(
    DoseTime current,
    void Function(DoseTime) apply,
  ) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current.hour, minute: current.minute),
    );
    if (picked != null) {
      setState(() => apply(DoseTime(picked.hour, picked.minute)));
    }
  }

  Future<void> _save(LifeSchedule schedule) async {
    setState(() => _saving = true);
    await ref.read(lifeScheduleProvider.notifier).save(schedule);
    // 생활시간이 바뀌면 기존 약들의 알림 시각도 다시 계산해야 한다.
    for (final medication in ref.read(medicationsProvider).value ?? []) {
      await ref.read(medicationsProvider.notifier).save(medication);
    }
    if (mounted) {
      setState(() => _saving = false);
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(lifeScheduleProvider);
    final p = AppPalette.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('생활시간 설정')),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('불러오지 못했어요: $e')),
        data: (loaded) {
          final schedule = _draft ?? loaded;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              Text(
                '기상·식사·취침 시각을 설정하면 "아침 식후 30분" 같은 복용 시각을\n'
                '실제 알림 시각으로 바꿔 드려요.',
                style: TextStyle(color: p.textSecondary, height: 1.4),
              ),
              const SizedBox(height: 16),
              _TimeRow(
                label: '기상',
                time: schedule.wakeUp,
                onTap: () => _pick(
                  schedule.wakeUp,
                  (t) => _draft = schedule.copyWith(wakeUp: t),
                ),
              ),
              _TimeRow(
                label: '아침 식사',
                time: schedule.breakfast,
                onTap: () => _pick(
                  schedule.breakfast,
                  (t) => _draft = schedule.copyWith(breakfast: t),
                ),
              ),
              _TimeRow(
                label: '점심 식사',
                time: schedule.lunch,
                onTap: () => _pick(
                  schedule.lunch,
                  (t) => _draft = schedule.copyWith(lunch: t),
                ),
              ),
              _TimeRow(
                label: '저녁 식사',
                time: schedule.dinner,
                onTap: () => _pick(
                  schedule.dinner,
                  (t) => _draft = schedule.copyWith(dinner: t),
                ),
              ),
              _TimeRow(
                label: '취침',
                time: schedule.sleep,
                onTap: () => _pick(
                  schedule.sleep,
                  (t) => _draft = schedule.copyWith(sleep: t),
                ),
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
            onPressed: _saving || async.value == null
                ? null
                : () => _save(_draft ?? async.value!),
            child: _saving
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('저장하기'),
          ),
        ),
      ),
    );
  }
}

class _TimeRow extends StatelessWidget {
  const _TimeRow({required this.label, required this.time, required this.onTap});

  final String label;
  final DoseTime time;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        title: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        trailing: Text(
          time.label,
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: p.accent,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        onTap: onTap,
      ),
    );
  }
}
