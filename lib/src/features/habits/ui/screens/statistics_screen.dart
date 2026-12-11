import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/content/app_dates.dart';
import '../../../../shared/content/app_strings.dart';
import '../../../../shared/design/design.dart';
import '../../../../shared/widgets/app_numeral.dart';
import '../../../../shared/widgets/app_surface.dart';
import '../../domain/domain.dart';
import '../providers/statistics_provider.dart';

/// What a habit's own history says about it.
///
/// Numbers only, and only numbers that come from data that exists. No projections, no
/// "on track to", no invented targets — the reference app fills this screen with
/// figures nobody can verify, and that is the one thing worth not copying.
class StatisticsScreen extends ConsumerWidget {
  const StatisticsScreen({
    super.key,
    required this.habitId,
    required this.habitTitle,
    required this.hue,
  });

  final String habitId;
  final String habitTitle;
  final double hue;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppPalette palette = context.palette;
    // Derived synchronously from the entry the detail screen already holds, so
    // there is no async state here — only "computed" or "not enough history".
    final HabitStatistics? statistics = ref.watch(
      habitStatisticsProvider(habitId),
    );

    return Scaffold(
      backgroundColor: palette.background,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            StatisticsHeader(
              title: habitTitle,
              onClose: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: statistics == null || statistics.isEmpty
                  ? const StatisticsEmpty()
                  : StatisticsBody(statistics: statistics, hue: hue),
            ),
          ],
        ),
      ),
    );
  }
}

class StatisticsHeader extends StatelessWidget {
  const StatisticsHeader({super.key, required this.title, required this.onClose});

  final String title;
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
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  AppStrings.statistics,
                  style: text.labelSmall?.copyWith(
                    color: palette.onSurfaceMuted,
                  ),
                ),
                Text(
                  title,
                  style: text.titleLarge,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class StatisticsBody extends StatelessWidget {
  const StatisticsBody({super.key, required this.statistics, required this.hue});

  final HabitStatistics statistics;
  final double hue;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final Color accent = context.habitRampFor(hue).accent;
    final double? rate = statistics.completionRate;

    return CustomScrollView(
      slivers: <Widget>[
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            0,
          ),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
        AppNumeral(
          value: rate == null ? AppStrings.noValue : AppDates.percent((rate * 100).round()),
          unit: AppStrings.statCompletion.toLowerCase(),
          scale: AppNumeralScale.xl,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          AppStrings.statOfDays(
            statistics.completedDays,
            statistics.requiredDays,
          ),
          style: text.bodySmall?.copyWith(color: palette.onSurfaceMuted),
        ),
        const SizedBox(height: AppSpacing.xl),
        AppSurface(
          child: Column(
            children: <Widget>[
              StatRow(
                label: AppStrings.statBestStreak,
                value: '${statistics.bestStreak}',
                accent: accent,
              ),
              if (statistics.bestWeekday != null) ...<Widget>[
                const SizedBox(height: AppSpacing.sm),
                StatRow(
                  label: AppStrings.statBestDay,
                  value: AppDates.weekdayLong(statistics.bestWeekday!),
                  accent: accent,
                ),
              ],
              if (statistics.slipDays > 0) ...<Widget>[
                const SizedBox(height: AppSpacing.sm),
                StatRow(
                  label: AppStrings.statSlips,
                  value: '${statistics.slipDays}',
                  accent: palette.danger,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        Text(
          AppStrings.statWeekdays,
          style: text.labelSmall?.copyWith(color: palette.onSurfaceMuted),
        ),
        const SizedBox(height: AppSpacing.sm),
        AppSurface(
          child: Column(
            children: <Widget>[
              for (int index = 0; index < statistics.weekdayRates.length; index++)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: WeekdayBar(
                    weekday: index + 1,
                    rate: statistics.weekdayRates[index],
                    accent: accent,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        Text(
          AppStrings.statTrend,
          style: text.labelSmall?.copyWith(color: palette.onSurfaceMuted),
        ),
        const SizedBox(height: AppSpacing.sm),
        if (statistics.scoreTrend.isEmpty)
          Text(
            AppStrings.statTrendEmpty,
            style: text.bodySmall?.copyWith(color: palette.onSurfaceMuted),
          )
        else
          ScoreTrendBars(points: statistics.scoreTrend, accent: accent),
        const SizedBox(height: AppSpacing.xl),
        Text(
          AppStrings.statMonths,
          style: text.labelSmall?.copyWith(color: palette.onSurfaceMuted),
        ),
        const SizedBox(height: AppSpacing.sm),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.huge,
          ),
          sliver: SliverList.separated(
            itemCount: statistics.months.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
            itemBuilder: (BuildContext context, int index) =>
                MonthBar(month: statistics.months[index], accent: accent),
          ),
        ),
      ],
    );
  }
}

/// A label and a figure on one line.
class StatRow extends StatelessWidget {
  const StatRow({
    super.key,
    required this.label,
    required this.value,
    required this.accent,
  });

  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Row(
      children: <Widget>[
        Expanded(
          child: Text(
            label,
            style: text.bodyMedium?.copyWith(color: palette.onSurfaceMuted),
          ),
        ),
        Text(value, style: text.bodyLarge?.copyWith(color: accent)),
      ],
    );
  }
}

/// One month: its name, its rate, and a bar showing it.
class MonthBar extends StatelessWidget {
  const MonthBar({super.key, required this.month, required this.accent});

  final MonthTotal month;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final double? rate = month.rate;
    final String name = AppDates.monthLong(
      Day(month.year, month.month, 1),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(name, style: text.bodyMedium),
            ),
            Text(
              rate == null ? AppStrings.noValue : AppDates.percent((rate * 100).round()),
              style: text.bodySmall?.copyWith(color: palette.onSurfaceMuted),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        ClipRRect(
          borderRadius: AppRadii.pillAll,
          child: SizedBox(
            height: 6,
            child: ColoredBox(
              color: palette.surfaceSunken,
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: (rate ?? 0).clamp(0.0, 1.0),
                child: ColoredBox(color: accent),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class StatisticsEmpty extends StatelessWidget {
  const StatisticsEmpty({super.key});

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Text(
          AppStrings.statEmpty,
          style: text.bodyMedium?.copyWith(color: palette.onSurfaceMuted),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

/// One weekday's completion rate.
///
/// Seven of these answer "when am I good at this", which no single percentage can. A
/// weekday without enough samples says so instead of drawing a misleading zero.
class WeekdayBar extends StatelessWidget {
  const WeekdayBar({
    super.key,
    required this.weekday,
    required this.rate,
    required this.accent,
  });

  final int weekday;
  final double? rate;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Row(
      children: <Widget>[
        SizedBox(
          width: 40,
          child: Text(
            AppDates.weekdayLong(weekday).substring(0, 3),
            style: text.bodySmall?.copyWith(color: palette.onSurfaceMuted),
          ),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: AppRadii.pillAll,
            child: SizedBox(
              height: 6,
              child: ColoredBox(
                color: palette.surfaceSunken,
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: (rate ?? 0).clamp(0.0, 1.0),
                  child: ColoredBox(color: accent),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        SizedBox(
          width: 40,
          child: Text(
            rate == null ? AppStrings.noValue : AppDates.percent((rate! * 100).round()),
            textAlign: TextAlign.end,
            style: text.bodySmall?.copyWith(color: palette.onSurfaceMuted),
          ),
        ),
      ],
    );
  }
}

/// The shape of the score over the last two weeks.
///
/// A row of slim bars rather than a line: at fourteen points, bars read as a rhythm and a
/// line reads as noise. Height is the score; a low bar is a bad week, visibly.
class ScoreTrendBars extends StatelessWidget {
  const ScoreTrendBars({super.key, required this.points, required this.accent});

  final List<({Day day, int score})> points;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return AppSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            height: 72,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                for (final ({Day day, int score}) point in points)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: accent.withValues(
                            alpha: 0.25 + 0.75 * (point.score / 100),
                          ),
                          borderRadius: BorderRadius.circular(2),
                        ),
                        child: SizedBox(height: 4 + 68 * (point.score / 100)),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(
                '${AppDates.ordinal(points.first.day.day)} '
                '${AppDates.monthShort(points.first.day)}',
                style: text.bodySmall?.copyWith(color: palette.onSurfaceMuted),
              ),
              Text(
                '${AppDates.ordinal(points.last.day.day)} '
                '${AppDates.monthShort(points.last.day)}',
                style: text.bodySmall?.copyWith(color: palette.onSurfaceMuted),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
