import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_utils.dart';
import '../../../domain/models/nutrition_models.dart';
import '../../providers/nutrition_providers.dart';

/// Pantalla de Historial Semanal de Comidas (últimos 7 días guardados en SQLite):
/// muestra promedios semanales, barras interactivas de proteína por día y el
/// desglose completo de comidas e ingredientes del día seleccionado.
class WeeklyNutritionHistoryScreen extends ConsumerStatefulWidget {
  const WeeklyNutritionHistoryScreen({super.key});

  @override
  ConsumerState<WeeklyNutritionHistoryScreen> createState() =>
      _WeeklyNutritionHistoryScreenState();
}

class _WeeklyNutritionHistoryScreenState
    extends ConsumerState<WeeklyNutritionHistoryScreen> {
  int _selectedIndex = 6; // Hoy por defecto (último elemento de los 7 días)

  static const _shortDayLabels = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];

  String _dayLetter(String dateKey) {
    final dt = DateTime.tryParse(dateKey);
    if (dt == null) return '-';
    return _shortDayLabels[(dt.weekday - 1).clamp(0, 6)];
  }

  String _dayNumber(String dateKey) {
    final dt = DateTime.tryParse(dateKey);
    if (dt == null) return '';
    return '${dt.day}';
  }

  @override
  Widget build(BuildContext context) {
    final weekAsync = ref.watch(weeklyNutritionHistoryProvider);
    final syncStatus = ref.watch(cloudSyncProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Historial Semanal'),
      ),
      body: weekAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) =>
            Center(child: Text('Error al cargar historial semanal: $err')),
        data: (days) {
          if (days.isEmpty) {
            return const Center(
              child: Text('Aún no hay comidas registradas esta semana.'),
            );
          }

          final safeIndex = _selectedIndex.clamp(0, days.length - 1);
          final selected = days[safeIndex];
          final loggedDays = days.where((d) => d.meals.isNotEmpty).toList();
          final avgProtein = loggedDays.isEmpty
              ? 0.0
              : loggedDays
                      .map((d) => d.totalProteinG)
                      .reduce((a, b) => a + b) /
                  loggedDays.length;
          final avgCalories = loggedDays.isEmpty
              ? 0.0
              : loggedDays
                      .map((d) => d.totalCalories.toDouble())
                      .reduce((a, b) => a + b) /
                  loggedDays.length;
          final goalHits = days
              .where((d) => d.meals.isNotEmpty && d.remainingProteinG <= 0)
              .length;

          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(weeklyNutritionHistoryProvider);
              if (syncStatus.isSignedIn) {
                await ref.read(cloudSyncProvider.notifier).syncNow();
              }
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
              children: [
                // 0. Respaldo en la Nube (Firebase Firestore)
                _FirebaseSyncCard(
                  isSignedIn: syncStatus.isSignedIn,
                  isSyncing: syncStatus.isSyncing,
                  userEmail: syncStatus.user?.email,
                  syncedMealsCount: syncStatus.syncedMealsCount,
                  errorMessage: syncStatus.errorMessage,
                  onConnect: () => ref
                      .read(cloudSyncProvider.notifier)
                      .signInWithGoogleAndSync(),
                  onSyncNow: () =>
                      ref.read(cloudSyncProvider.notifier).syncNow(),
                  onSignOut: () =>
                      ref.read(cloudSyncProvider.notifier).signOut(),
                ),
                const SizedBox(height: 12),

                // 1. Resumen Semanal
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceHighlight,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _WeekStat(
                          label: 'Prom. Proteína',
                          value: '${avgProtein.toStringAsFixed(0)} g',
                          accent: AppColors.neonGreenBright,
                        ),
                      ),
                      Expanded(
                        child: _WeekStat(
                          label: 'Prom. Calorías',
                          value: '${avgCalories.toStringAsFixed(0)}',
                          accent: Colors.white,
                        ),
                      ),
                      Expanded(
                        child: _WeekStat(
                          label: 'Metas clavadas',
                          value: '$goalHits / 7',
                          accent: AppColors.athleticAmber,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // 2. Gráfica de barras interactiva de los últimos 7 días
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Últimos 7 días (Proteína)',
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                            Text(
                              'Meta: ${selected.goals.proteinGoalG.toStringAsFixed(0)}g',
                              style: const TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          height: 136,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              for (var i = 0; i < days.length; i++)
                                Expanded(
                                  child: _DayBarColumn(
                                    day: days[i],
                                    letter: _dayLetter(days[i].dateKey),
                                    dayNum: _dayNumber(days[i].dateKey),
                                    selected: i == safeIndex,
                                    onTap: () =>
                                        setState(() => _selectedIndex = i),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),

                // 3. Encabezado del día seleccionado
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        selected.dateKey == AppDateUtils.todayKey()
                            ? 'Hoy (${selected.dateKey})'
                            : AppDateUtils.formatFriendlyDate(
                                DateTime.tryParse(selected.dateKey) ??
                                    DateTime.now(),
                              ),
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ),
                    Text(
                      '${selected.totalProteinG.toStringAsFixed(0)}g P · ${selected.totalCalories} kcal',
                      style: const TextStyle(
                        color: AppColors.neonGreenDim,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                if (selected.meals.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(22),
                      child: Column(
                        children: const [
                          Icon(
                            Icons.restaurant_menu_rounded,
                            size: 32,
                            color: AppColors.textMuted,
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Sin comidas registradas este día',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  for (final meal in selected.meals) ...[
                    _HistoryMealCard(meal: meal),
                    const SizedBox(height: 10),
                  ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _WeekStat extends StatelessWidget {
  const _WeekStat({
    required this.label,
    required this.value,
    required this.accent,
  });

  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.onDarkSecondary,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            color: accent,
            fontSize: 19,
            fontWeight: FontWeight.w900,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _DayBarColumn extends StatelessWidget {
  const _DayBarColumn({
    required this.day,
    required this.letter,
    required this.dayNum,
    required this.selected,
    required this.onTap,
  });

  final DailyNutritionSummary day;
  final String letter;
  final String dayNum;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ratio = day.proteinProgress.clamp(0.0, 1.0);
    final metGoal = day.meals.isNotEmpty && day.remainingProteinG <= 0;
    final barHeight = day.meals.isEmpty ? 6.0 : (14.0 + ratio * 66.0);

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Text(
            day.meals.isEmpty ? '-' : '${day.totalProteinG.toStringAsFixed(0)}g',
            style: TextStyle(
              color: selected ? AppColors.textPrimary : AppColors.textMuted,
              fontSize: 10,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            width: selected ? 24 : 18,
            height: barHeight,
            decoration: BoxDecoration(
              color: metGoal
                  ? AppColors.neonGreen
                  : (selected ? AppColors.ink : AppColors.border),
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            decoration: BoxDecoration(
              color: selected ? AppColors.ink : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              children: [
                Text(
                  letter,
                  style: TextStyle(
                    color: selected ? Colors.white : AppColors.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  dayNum,
                  style: TextStyle(
                    color: selected
                        ? Colors.white.withValues(alpha: 0.78)
                        : AppColors.textMuted,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryMealCard extends StatelessWidget {
  const _HistoryMealCard({required this.meal});

  final Meal meal;

  @override
  Widget build(BuildContext context) {
    final hasPhoto =
        meal.photoPath != null && File(meal.photoPath!).existsSync();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (hasPhoto) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.file(
                      File(meal.photoPath!),
                      width: 46,
                      height: 46,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        meal.mealType.label,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        AppDateUtils.formatTime(meal.loggedAt),
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${meal.totalProteinG.toStringAsFixed(0)}g P',
                      style: const TextStyle(
                        color: AppColors.neonGreenDim,
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      '${meal.totalCalories} kcal',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            if (meal.items.isNotEmpty) ...[
              const SizedBox(height: 10),
              const Divider(height: 1),
              const SizedBox(height: 8),
              for (final item in meal.items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${item.name} (${item.estimatedQuantity})',
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      Text(
                        '${item.proteinG.toStringAsFixed(0)}g P · ${item.calories} kcal',
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
            if (meal.coachFeedback != null &&
                meal.coachFeedback!.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  meal.coachFeedback!,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FirebaseSyncCard extends StatelessWidget {
  const _FirebaseSyncCard({
    required this.isSignedIn,
    required this.isSyncing,
    required this.userEmail,
    required this.syncedMealsCount,
    required this.errorMessage,
    required this.onConnect,
    required this.onSyncNow,
    required this.onSignOut,
  });

  final bool isSignedIn;
  final bool isSyncing;
  final String? userEmail;
  final int syncedMealsCount;
  final String? errorMessage;
  final VoidCallback onConnect;
  final VoidCallback onSyncNow;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: isSignedIn
                      ? const Color(0xFFEAF7E8)
                      : AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  isSignedIn
                      ? Icons.cloud_done_rounded
                      : Icons.cloud_upload_outlined,
                  size: 19,
                  color: isSignedIn
                      ? const Color(0xFF2E7D32)
                      : AppColors.textPrimary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isSignedIn
                          ? 'Respaldo Firebase activo'
                          : 'Respaldo en la nube (Firebase)',
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                    Text(
                      isSignedIn
                          ? (userEmail ?? 'Cuenta conectada') +
                              (syncedMealsCount > 0
                                  ? ' · $syncedMealsCount registros'
                                  : '')
                          : 'Guarda tus comidas semanales en Cloud Firestore.',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              if (isSyncing)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else if (isSignedIn) ...[
                IconButton(
                  tooltip: 'Sincronizar ahora',
                  icon: const Icon(Icons.sync_rounded, size: 20),
                  onPressed: onSyncNow,
                ),
                IconButton(
                  tooltip: 'Desconectar',
                  icon: const Icon(
                    Icons.logout_rounded,
                    size: 19,
                    color: AppColors.textMuted,
                  ),
                  onPressed: onSignOut,
                ),
              ] else
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF1E2226),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    minimumSize: Size.zero,
                    textStyle: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onPressed: onConnect,
                  child: const Text('Conectar'),
                ),
            ],
          ),
          if (errorMessage != null && errorMessage!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              errorMessage!,
              style: const TextStyle(color: Color(0xFFC62828), fontSize: 11.5),
            ),
          ],
        ],
      ),
    );
  }
}

