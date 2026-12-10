import 'package:flutter/material.dart';

import '../../../../shared/content/app_dates.dart';
import '../../../../shared/content/app_strings.dart';
import '../../../../shared/design/design.dart';
import '../../domain/domain.dart';

/// One line of the milestone feed: a month heading, or an entry.
sealed class TimelineRow {
  const TimelineRow();
}

/// "December 2026".
final class TimelineMonthRow extends TimelineRow {
  const TimelineMonthRow(this.label);

  final String label;
}

/// A single milestone.
final class TimelineMilestoneRow extends TimelineRow {
  const TimelineMilestoneRow(this.milestone);

  final Milestone milestone;
}

/// Groups milestones under month headings, preserving the newest-first order.
List<TimelineRow> groupMilestones(List<Milestone> milestones) {
  final List<TimelineRow> rows = <TimelineRow>[];
  int lastYear = -1;
  int lastMonth = -1;

  for (final Milestone milestone in milestones) {
    if (milestone.day.year != lastYear || milestone.day.month != lastMonth) {
      lastYear = milestone.day.year;
      lastMonth = milestone.day.month;
      rows.add(
        TimelineMonthRow(
          '${AppDates.monthLong(milestone.day)} ${milestone.day.year}',
        ),
      );
    }
    rows.add(TimelineMilestoneRow(milestone));
  }
  return rows;
}

/// A month heading. Small, tracked, and quiet — it is a separator, not content.
class MonthHeaderTile extends StatelessWidget {
  const MonthHeaderTile({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
        top: AppSpacing.lg,
        bottom: AppSpacing.sm,
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: context.palette.onSurfaceMuted,
        ),
      ),
    );
  }
}

/// One milestone: a marked point on a vertical thread.
///
/// The thread is what makes a list feel like a chronology rather than a table —
/// and it is drawn with a `Positioned` line inside a `Stack`, not an `Expanded`
/// inside a `Column`, because a sliver item has unbounded height and that
/// combination throws.
class MilestoneTile extends StatelessWidget {
  const MilestoneTile({
    super.key,
    required this.milestone,
    required this.hue,
  });

  final Milestone milestone;
  final double hue;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final Color accent = context.habitRampFor(hue).accent;

    final bool isNegative = milestone.kind == MilestoneKind.slip;
    final Color colour = isNegative ? palette.danger : accent;
    final IconData icon = switch (milestone.kind) {
      MilestoneKind.started => AppIcons.started,
      MilestoneKind.streakThreshold => AppIcons.milestone,
      MilestoneKind.comeback => AppIcons.comeback,
      MilestoneKind.slip => AppIcons.slip,
      MilestoneKind.perfectMonth => AppIcons.perfectMonth,
      MilestoneKind.noteText => AppIcons.noteSend,
      MilestoneKind.notePhoto => AppIcons.notePhoto,
      MilestoneKind.noteVoice => AppIcons.noteVoice,
    };
    final String title = switch (milestone.kind) {
      MilestoneKind.started => AppStrings.milestoneStarted,
      MilestoneKind.streakThreshold => AppStrings.milestoneStreak(
        milestone.threshold ?? milestone.value,
      ),
      MilestoneKind.comeback => AppStrings.milestoneComeback(milestone.value),
      MilestoneKind.slip => AppStrings.milestoneSlip,
      MilestoneKind.perfectMonth => AppStrings.milestonePerfectMonth,
      MilestoneKind.noteText => AppStrings.milestoneNote,
      MilestoneKind.notePhoto => AppStrings.milestonePhoto,
      MilestoneKind.noteVoice => AppStrings.milestoneVoice,
    };

    return Stack(
      children: <Widget>[
        // The thread, behind the dot, spanning the full row height.
        Positioned(
          left: 15,
          top: 0,
          bottom: 0,
          child: Container(width: AppSizes.hairline, color: palette.border),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              Container(
                width: 31,
                height: 31,
                decoration: BoxDecoration(
                  color: palette.background,
                  shape: BoxShape.circle,
                  border: Border.all(color: colour, width: AppSizes.hairline),
                ),
                child: Icon(icon, size: 15, color: colour),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  decoration: BoxDecoration(
                    color: palette.surface,
                    borderRadius: AppRadii.mdAll,
                    border: Border.all(
                      color: palette.border,
                      width: AppSizes.hairline,
                    ),
                  ),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          title,
                          style: text.bodyMedium,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        '${AppDates.ordinal(milestone.day.day)} '
                        '${AppDates.monthShort(milestone.day)}',
                        style: text.bodySmall?.copyWith(
                          color: palette.onSurfaceMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
