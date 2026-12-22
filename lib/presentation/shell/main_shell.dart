import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../data/services/app_update_service.dart';
import '../../data/services/rest_timer_overlay_service.dart';
import '../../domain/models/coach_bro_models.dart';
import '../features/dashboard/dashboard_screen.dart';
import '../features/nutrition/meal_scan_sheet.dart';
import '../features/nutrition/nutrition_screen.dart';
import '../features/progress/progress_screen.dart';
import '../features/workout/active_workout_screen.dart';
import '../features/workout/routine_overview_screen.dart';
import '../providers/database_provider.dart';
import '../providers/progress_providers.dart';
import '../providers/workout_providers.dart';
import '../widgets/coach_bro_banner.dart';
import '../widgets/coach_bro_welcome_sheet.dart';
import '../widgets/floating_rest_timer.dart';
import '../widgets/gymbro_floating_modal.dart';
import '../widgets/gymbro_story_cutscene.dart';
import '../widgets/gymbro_update_modal.dart';

class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell>
    with WidgetsBindingObserver {
  static const _tourSeenKey = 'gymbro_tour_v4_seen';
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(() async {
      await ref.read(activeWorkoutProvider.notifier).restoreActiveSessionIfAny();
      await _maybeShowFirstLaunchTour();
      await _checkForAppUpdate();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      final timer = ref.read(restTimerProvider);
      if (timer.isActive && !timer.isPaused && timer.remainingSeconds > 0) {
        RestTimerOverlayService.startOverlay(
          remainingSeconds: timer.remainingSeconds,
          exerciseLabel: timer.exerciseLabel,
        );
      }
    } else if (state == AppLifecycleState.resumed) {
      RestTimerOverlayService.stopOverlay().then((snapshot) {
        if (!mounted || snapshot == null || !snapshot.wasRunning) return;
        ref
            .read(restTimerProvider.notifier)
            .syncFromOverlay(
              remainingSeconds: snapshot.remainingSeconds,
              dismissed: snapshot.dismissed,
            );
      });
    }
  }

  Future<void> _checkForAppUpdate() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    final info = await AppUpdateService().checkForUpdate();
    if (!mounted || info == null || !info.hasUpdate) return;
    await GymBroUpdateModal.show(context, info: info);
  }

  Future<void> _maybeShowFirstLaunchTour() async {
    final db = ref.read(appDatabaseProvider);
    final seen = await db.getSetting(_tourSeenKey);
    if (seen == '1' || !mounted) return;
    final currentDay = await ref.read(recommendedRoutineDayProvider.future);
    final latestWeight = await ref.read(latestBodyWeightProvider.future);
    await db.setSetting(_tourSeenKey, '1');
    if (!mounted) return;

    // Escena RPG caricaturesca de bienvenida donde GymBro se interpone y te da tu misión
    await GymBroStoryCutscene.show(
      context,
      barrierDismissible: false,
      lines: const [
        GymBroStoryLine(
          mood: CoachBroMood.greeting,
          missionBadge: 'NUEVA MISIÓN',
          text:
              '¡HEY, CRACK! ¡Alto ahí! Soy GymBro, tu coach de hierro y nutrición. A partir de hoy vamos a transformar tu físico juntos.',
        ),
        GymBroStoryLine(
          mood: CoachBroMood.hype,
          missionBadge: 'CAPÍTULO 1 · TU PLAN',
          text:
              'Tu misión es clara: bajar grasa sin sacrificar músculo, cumplir tu proteína diaria y subir cargas cada semana.',
        ),
        GymBroStoryLine(
          mood: CoachBroMood.whistle,
          missionBadge: 'CAPÍTULO 1 · TU PLAN',
          text:
              'Antes de entrar al gimnasio, dime tu peso, estatura y qué máquinas tienes disponibles para calcular tus calorías exactas. ¡Vamos!',
        ),
      ],
    );
    if (!mounted) return;

    await CoachBroWelcomeSheet.show(
      context,
      initialDayNumber: currentDay.dayNumber,
      initialWeightKg: latestWeight?.weightKg ?? 94.0,
      barrierDismissible: false,
      onSyncDay: (dayNumber) {
        ref.read(routineDaySyncControllerProvider).setTodayRoutineDay(dayNumber);
      },
      onCompletePlan: (result) async {
        await ref
            .read(routineDaySyncControllerProvider)
            .applyOnboardingPlan(result);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      DashboardScreen(
        onNavigateToTab: (index) => setState(() => _selectedIndex = index),
      ),
      const RoutineOverviewScreen(),
      const NutritionScreen(),
      const ProgressScreen(),
    ];

    return Scaffold(
      body: Stack(
        children: [
          IndexedStack(
            index: _selectedIndex,
            children: screens,
          ),
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: FloatingRestTimer(),
          ),
        ],
      ),
      bottomNavigationBar: _MinimalBottomBar(
        selectedIndex: _selectedIndex,
        onSelectTab: (idx) => setState(() => _selectedIndex = idx),
        onCenterPlusTap: () => _openQuickActionSheet(context),
      ),
    );
  }

  void _openQuickActionSheet(BuildContext context) {
    HapticFeedback.lightImpact();
    showGymBroFloatingModal<void>(
      context: context,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Row(
            children: [
              CoachBroAvatar(
                mood: CoachBroMood.hype,
                size: 58,
                frameless: true,
              ),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '¿Qué registramos hoy?',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Acceso rápido para tu sesión y macros.',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
              const SizedBox(height: 18),
              _QuickActionTile(
                icon: Icons.fitness_center_rounded,
                title: 'Entreno de Hoy',
                subtitle: 'Iniciar o reanudar tu sesión offline',
                onTap: () async {
                  Navigator.of(ctx).pop();
                  final active = ref.read(activeWorkoutProvider);
                  if (!active.hasActiveSession) {
                    final day = await ref.read(
                      recommendedRoutineDayProvider.future,
                    );
                    await ref
                        .read(activeWorkoutProvider.notifier)
                        .startOrResumeDay(day);
                  }
                  if (context.mounted) {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const ActiveWorkoutScreen(),
                      ),
                    );
                  }
                },
              ),
              const SizedBox(height: 10),
              _QuickActionTile(
                icon: Icons.camera_alt_rounded,
                title: 'Escanear Comida con IA',
                subtitle: 'Foto o texto para calcular proteína y kcal',
                onTap: () {
                  Navigator.of(ctx).pop();
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const MealScanScreen(),
                    ),
                  );
                },
              ),
              const SizedBox(height: 10),
              _QuickActionTile(
                icon: Icons.directions_walk_rounded,
                title: 'Sumar +1,000 Pasos',
                subtitle: 'Acelera tu NEAT hacia la meta de 10k',
                onTap: () async {
                  Navigator.of(ctx).pop();
                  await ref
                      .read(progressControllerProvider)
                      .addTodaySteps(1000);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('GymBro: ¡+1,000 pasos sumados hoy!'),
                      ),
                    );
                  }
                },
              ),
            ],
          ),
    );
  }
}

class _MinimalBottomBar extends StatelessWidget {
  const _MinimalBottomBar({
    required this.selectedIndex,
    required this.onSelectTab,
    required this.onCenterPlusTap,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelectTab;
  final VoidCallback onCenterPlusTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          top: BorderSide(color: AppColors.border, width: 1),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 68,
          child: Row(
            children: [
              _NavItem(
                icon: Icons.home_outlined,
                selectedIcon: Icons.home_rounded,
                label: 'Hoy',
                selected: selectedIndex == 0,
                onTap: () => onSelectTab(0),
              ),
              _NavItem(
                icon: Icons.calendar_today_outlined,
                selectedIcon: Icons.calendar_today_rounded,
                label: 'Rutina',
                selected: selectedIndex == 1,
                onTap: () => onSelectTab(1),
              ),
              Expanded(
                child: Center(
                  child: GestureDetector(
                    onTap: onCenterPlusTap,
                    child: Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: AppColors.ink,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.16),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.add_rounded,
                        color: Colors.white,
                        size: 28,
                      ),
                    ),
                  ),
                ),
              ),
              _NavItem(
                icon: Icons.restaurant_outlined,
                selectedIcon: Icons.restaurant_rounded,
                label: 'Nutrición',
                selected: selectedIndex == 2,
                onTap: () => onSelectTab(2),
              ),
              _NavItem(
                icon: Icons.show_chart_outlined,
                selectedIcon: Icons.show_chart_rounded,
                label: 'Progreso',
                selected: selectedIndex == 3,
                onTap: () => onSelectTab(3),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.neonGreenDim : AppColors.textMuted;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(selected ? selectedIcon : icon, color: color, size: 23),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 10.5,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.ink,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w800,
                      fontSize: 14.5,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}
