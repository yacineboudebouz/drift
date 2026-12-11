import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/content/app_dates.dart';
import '../../../../shared/content/app_strings.dart';
import '../../../../shared/design/design.dart';
import '../../../../shared/widgets/app_pill.dart';
import '../../../../shared/widgets/app_surface.dart';
import '../../data/providers/habit_repository_providers.dart';
import '../../domain/domain.dart';
import '../providers/archive_provider.dart';

/// Habits that were put away, with a way back.
class ArchiveScreen extends ConsumerWidget {
  const ArchiveScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppPalette palette = context.palette;
    final AsyncValue<List<Habit>> archived = ref.watch(archivedHabitsProvider);

    return Scaffold(
      backgroundColor: palette.background,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            ArchiveHeader(onClose: () => Navigator.of(context).pop()),
            Expanded(
              child: switch (archived) {
                AsyncData<List<Habit>>(value: final List<Habit> habits) =>
                  habits.isEmpty
                      ? const ArchiveEmpty()
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.lg,
                            AppSpacing.sm,
                            AppSpacing.lg,
                            AppSpacing.huge,
                          ),
                          itemCount: habits.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: AppSpacing.listGap),
                          itemBuilder: (BuildContext context, int index) =>
                              ArchivedHabitRow(habit: habits[index]),
                        ),
                AsyncError<List<Habit>>() => const ArchiveEmpty(),
                _ => const Center(child: CircularProgressIndicator()),
              },
            ),
          ],
        ),
      ),
    );
  }
}

class ArchiveHeader extends StatelessWidget {
  const ArchiveHeader({super.key, required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.sm,
        AppSpacing.sm,
        AppSpacing.lg,
        0,
      ),
      child: Row(
        children: <Widget>[
          Semantics(
            button: true,
            label: 'Back',
            excludeSemantics: true,
            child: GestureDetector(
              onTap: onClose,
              behavior: HitTestBehavior.opaque,
              child: SizedBox(
                width: AppSizes.tapTarget,
                height: AppSizes.tapTarget,
                child: Icon(AppIcons.back, color: palette.onSurface),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(AppStrings.archive, style: text.titleLarge),
        ],
      ),
    );
  }
}

/// One archived habit, and the way to put it back.
class ArchivedHabitRow extends ConsumerWidget {
  const ArchivedHabitRow({super.key, required this.habit});

  final Habit habit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final HabitColorRamp ramp = context.habitRampFor(habit.hue);

    return ClipRRect(
      borderRadius: AppRadii.lgAll,
      child: Stack(
        children: <Widget>[
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: 3,
            child: ColoredBox(
              // Dimmed, because this row is not live. Same filing system, quieter.
              color: ramp.accent.withValues(alpha: 0.45),
            ),
          ),
          AppSurface(
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        habit.title,
                        style: text.bodyLarge,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        'Started ${AppDates.ordinal(habit.startDay.day)} '
                        '${AppDates.monthShort(habit.startDay)}',
                        style: text.bodySmall?.copyWith(
                          color: palette.onSurfaceMuted,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                AppPill(
                  label: AppStrings.restore,
                  onTap: () => ref
                      .read(habitRepositoryProvider)
                      .setArchived(habit.id, archived: false),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ArchiveEmpty extends StatelessWidget {
  const ArchiveEmpty({super.key});

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(AppStrings.archiveEmpty, style: text.titleLarge),
            const SizedBox(height: AppSpacing.sm),
            Text(
              AppStrings.archiveEmptyBody,
              style: text.bodyMedium?.copyWith(color: palette.onSurfaceMuted),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
