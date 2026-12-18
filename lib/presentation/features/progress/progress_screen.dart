import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/unit_converter.dart';
import '../../../domain/models/coach_bro_models.dart';
import '../../../domain/models/progress_models.dart';
import '../../providers/coach_bro_providers.dart';
import '../../providers/progress_providers.dart';
import '../../providers/workout_providers.dart';
import '../../widgets/coach_bro_banner.dart';
import '../../widgets/section_header.dart';

/// Pantalla de Progreso Corporal, Pasos, PRs y Historial de Entrenamientos.
class ProgressScreen extends ConsumerWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unit = ref.watch(weightDisplayUnitProvider);
    final weightHistoryAsync = ref.watch(bodyWeightHistoryProvider);
    final stepsAsync = ref.watch(todayStepsProvider);
    final prsAsync = ref.watch(personalRecordsProvider);
    final sessionsAsync = ref.watch(completedSessionsProvider);
    final coachInteraction = ref.watch(coachBroInteractionProvider);

    final coachMessage = CoachBroDialogueEngine.forProgress(
      weights: weightHistoryAsync.asData?.value ?? const [],
      steps: stepsAsync.asData?.value,
      prs: prsAsync.asData?.value ?? const [],
      unit: unit,
      tapCycle: coachInteraction.progressTapCount,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Progreso & PRs'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: SegmentedButton<WeightUnit>(
              showSelectedIcon: false,
              style: ButtonStyle(
                visualDensity: VisualDensity.compact,
                backgroundColor: WidgetStateProperty.resolveWith(
                  (s) => s.contains(WidgetState.selected)
                      ? AppColors.neonGreen
                      : AppColors.surfaceVariant,
                ),
                foregroundColor: WidgetStateProperty.resolveWith(
                  (s) => s.contains(WidgetState.selected)
                      ? const Color(0xFF0A0D00)
                      : AppColors.textSecondary,
                ),
              ),
              segments: const [
                ButtonSegment(value: WeightUnit.kg, label: Text('kg')),
                ButtonSegment(value: WeightUnit.lb, label: Text('lb')),
              ],
              selected: {unit},
              onSelectionChanged: (sel) =>
                  ref.read(weightDisplayUnitProvider.notifier).setUnit(sel.first),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(bodyWeightHistoryProvider);
          ref.invalidate(todayStepsProvider);
          ref.invalidate(personalRecordsProvider);
          ref.invalidate(completedSessionsProvider);
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
          children: [
            CoachBroBanner(
              coachMessage: coachMessage,
              compact: true,
              onPoke: () =>
                  ref.read(coachBroInteractionProvider.notifier).pokeProgress(),
            ),
            const SizedBox(height: 16),

            // 1. Gráfica de Tendencia de Peso Corporal
            SectionHeader(
              title: 'Tendencia de Peso (${unit.label})',
              subtitle: 'Recomposición corporal semanal',
              trailing: TextButton.icon(
                onPressed: () => _openLogWeightDialog(context, ref, unit),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Registrar'),
              ),
            ),
            const SizedBox(height: 10),
            Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 18, 18, 14),
                child: weightHistoryAsync.when(
                  loading: () => const SizedBox(
                    height: 180,
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (e, _) => Text('Error: $e'),
                  data: (entries) => _WeightTrendChart(
                    entries: entries,
                    unit: unit,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 20),

            // 2. Pasos Diarios
            const SectionHeader(
              title: 'Pasos Diarios',
              subtitle: 'NEAT activo · Meta 10,000 pasos',
            ),
            const SizedBox(height: 10),
            stepsAsync.when(
              loading: () => const Card(
                child: SizedBox(
                  height: 80,
                  child: Center(child: CircularProgressIndicator()),
                ),
              ),
              error: (e, _) => Text('$e'),
              data: (entry) => Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${entry.steps} / ${entry.goal} pasos',
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          Text(
                            '${(entry.progress * 100).clamp(0, 150).toStringAsFixed(0)}%',
                            style: const TextStyle(
                              color: AppColors.athleticAmber,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          value: entry.progress.clamp(0.0, 1.0),
                          minHeight: 8,
                          backgroundColor: AppColors.surfaceVariant,
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            AppColors.athleticAmber,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        children: [
                          ActionChip(
                            label: const Text('+1,000'),
                            onPressed: () => ref
                                .read(progressControllerProvider)
                                .addTodaySteps(1000),
                          ),
                          ActionChip(
                            label: const Text('+2,500'),
                            onPressed: () => ref
                                .read(progressControllerProvider)
                                .addTodaySteps(2500),
                          ),
                          ActionChip(
                            label: const Text('Meta 10k'),
                            onPressed: () => ref
                                .read(progressControllerProvider)
                                .setTodaySteps(entry.goal),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 22),

            // 3. Récords Personales (PRs)
            const SectionHeader(
              title: 'Récords Personales (PRs)',
              subtitle: 'Mejor marca y 1RM estimado por ejercicio o variante',
            ),
            const SizedBox(height: 10),
            prsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Text('$e'),
              data: (records) {
                if (records.isEmpty) {
                  return const Card(
                    child: Padding(
                      padding: EdgeInsets.all(18),
                      child: Text(
                        'Completa tu primer entrenamiento para calcular tus PRs automáticamente.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    ),
                  );
                }
                return Column(
                  children: [
                    for (final pr in records.take(10)) ...[
                      Card(
                        child: ListTile(
                          leading: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: AppColors.neonGreen.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.emoji_events_rounded,
                              color: AppColors.neonGreen,
                            ),
                          ),
                          title: Text(
                            pr.exerciseName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                          subtitle: Text(
                            '${UnitConverter.formatWeight(pr.weight, pr.unit)} × ${pr.reps} reps · ${AppDateUtils.formatShortDate(pr.achievedAt)}',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '${UnitConverter.convert(pr.estimated1RmKg, WeightUnit.kg, unit).toStringAsFixed(1)} ${unit.label}',
                                style: const TextStyle(
                                  color: AppColors.neonGreen,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 14,
                                ),
                              ),
                              const Text(
                                '1RM est.',
                                style: TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ],
                );
              },
            ),

            const SizedBox(height: 20),

            // 4. Historial de Entrenamientos Completados
            const SectionHeader(
              title: 'Historial de Sesiones',
              subtitle: 'Guardado 100% local en SQLite',
            ),
            const SizedBox(height: 10),
            sessionsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Text('$e'),
              data: (sessions) {
                if (sessions.isEmpty) {
                  return const Card(
                    child: Padding(
                      padding: EdgeInsets.all(18),
                      child: Text(
                        'Aún no hay entrenamientos finalizados.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    ),
                  );
                }

                return Column(
                  children: [
                    for (final session in sessions) ...[
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      session.routineDayTitle,
                                      style: const TextStyle(
                                        color: AppColors.textPrimary,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 14.5,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    AppDateUtils.formatShortDate(
                                      session.startedAt,
                                    ),
                                    style: const TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 10,
                                runSpacing: 6,
                                children: [
                                  Text(
                                    '${session.completedSetsCount} series',
                                    style: const TextStyle(
                                      color: AppColors.neonGreen,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12,
                                    ),
                                  ),
                                  Text(
                                    'Volumen: ${UnitConverter.convert(session.totalVolumeKg, WeightUnit.kg, unit).toStringAsFixed(0)} ${unit.label}',
                                    style: const TextStyle(
                                      color: AppColors.electricCyan,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12,
                                    ),
                                  ),
                                  if (session.cardioCompleted)
                                    const Text(
                                      'Cardio Finisher ✓',
                                      style: TextStyle(
                                        color: AppColors.athleticAmber,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12,
                                      ),
                                    ),
                                ],
                              ),
                              if (session.notes != null &&
                                  session.notes!.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Text(
                                  session.notes!,
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openLogWeightDialog(
    BuildContext context,
    WidgetRef ref,
    WeightUnit unit,
  ) async {
    final latest = await ref.read(latestBodyWeightProvider.future);
    final initial = UnitConverter.convert(
      latest?.weightKg ?? 94.2,
      WeightUnit.kg,
      unit,
    );
    final ctrl = TextEditingController(text: initial.toStringAsFixed(1));
    final notesCtrl = TextEditingController();

    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text('Registrar peso (${unit.label})'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: ctrl,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(labelText: 'Peso (${unit.label})'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: notesCtrl,
              decoration: const InputDecoration(
                labelText: 'Nota opcional',
                hintText: 'Ej: En ayunas',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () async {
              final value = double.tryParse(ctrl.text.replaceAll(',', '.'));
              if (value == null || value <= 0) return;
              await ref.read(progressControllerProvider).logWeight(
                    value: value,
                    unit: unit,
                    notes: notesCtrl.text.trim().isEmpty
                        ? null
                        : notesCtrl.text.trim(),
                  );
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }
}

class _WeightTrendChart extends StatelessWidget {
  const _WeightTrendChart({
    required this.entries,
    required this.unit,
  });

  final List<BodyWeightEntry> entries;
  final WeightUnit unit;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return const SizedBox(
        height: 150,
        child: Center(
          child: Text(
            'Registra tu peso corporal para ver tu curva de tendencia.',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ),
      );
    }

    final spots = <FlSpot>[];
    var minY = double.infinity;
    var maxY = double.negativeInfinity;

    for (var i = 0; i < entries.length; i++) {
      final y = UnitConverter.convert(
        entries[i].weightKg,
        WeightUnit.kg,
        unit,
      );
      spots.add(FlSpot(i.toDouble(), double.parse(y.toStringAsFixed(1))));
      if (y < minY) minY = y;
      if (y > maxY) maxY = y;
    }

    final padding = (maxY - minY) < 1.0 ? 2.0 : (maxY - minY) * 0.25;

    return SizedBox(
      height: 190,
      child: LineChart(
        LineChartData(
          minY: (minY - padding).floorToDouble(),
          maxY: (maxY + padding).ceilToDouble(),
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            getDrawingHorizontalLine: (_) =>
                const FlLine(color: AppColors.border, strokeWidth: 0.8),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 42,
                getTitlesWidget: (val, _) => Text(
                  val.toStringAsFixed(0),
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 10.5,
                  ),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: entries.length > 5 ? (entries.length / 4) : 1,
                getTitlesWidget: (val, _) {
                  final idx = val.round();
                  if (idx < 0 || idx >= entries.length) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      AppDateUtils.formatShortDate(entries[idx].recordedAt),
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 10,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              color: AppColors.neonGreen,
              barWidth: 3,
              dotData: FlDotData(
                show: true,
                getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                  radius: 4,
                  color: AppColors.neonGreen,
                  strokeWidth: 2,
                  strokeColor: AppColors.background,
                ),
              ),
              belowBarData: BarAreaData(
                show: true,
                color: AppColors.neonGreen.withValues(alpha: 0.14),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
