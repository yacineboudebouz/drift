import 'package:flutter/material.dart';

import '../../../../shared/content/app_dates.dart';
import '../../../../shared/content/app_strings.dart';
import '../../../../shared/design/design.dart';
import '../../domain/domain.dart';

/// One milestone: a tan pill row — badge, what happened, when.
///
/// The newest milestone wears the full accent badge; older streaks sit in
/// the habit's palest tint, a slip turns danger, and "started" keeps
/// amber, so the feed reads newest-loudest without any thread or axis.
class MilestoneTile extends StatelessWidget {
  const MilestoneTile({
    super.key,
    required this.milestone,
    required this.hue,
    this.isFirst = false,
  });

  final Milestone milestone;
  final double hue;

  /// The newest entry in the feed, drawn with a solid badge.
  final bool isFirst;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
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

    final HabitColorRamp ramp = context.habitRampFor(hue);
    final (Color badgeColour, Color badgeGlyph) = switch (milestone.kind) {
      MilestoneKind.slip => (
        palette.danger.withValues(alpha: 0.15),
        palette.danger,
      ),
      MilestoneKind.started => (
        palette.warning.withValues(alpha: 0.30),
        palette.warning,
      ),
      _ =>
        isFirst
            ? (palette.accent, palette.onAccent)
            : (ramp.weakest, ramp.accent),
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: palette.surfaceSunken,
          borderRadius: AppRadii.lgAll,
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: badgeColour,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 17, color: badgeGlyph),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                title,
                style: text.bodyLarge?.copyWith(
                  color: palette.onSurface,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              '${AppDates.ordinal(milestone.day.day)} '
              '${AppDates.monthShort(milestone.day)}',
              style: text.bodySmall?.copyWith(color: palette.onSurfaceMuted),
            ),
          ],
        ),
      ),
    );
  }
}
