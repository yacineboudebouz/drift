import 'package:flutter/material.dart';

import '../../../../shared/design/design.dart';

/// The habit named at the top-right of its own screens: a pale pill in the
/// habit's colour, its glyph and its name.
///
/// Shared by statistics and achievements so both screens answer "which
/// habit is this about" in the same visual voice.
class HabitChip extends StatelessWidget {
  const HabitChip({
    super.key,
    required this.title,
    required this.hue,
    required this.iconIndex,
  });

  final String title;
  final double hue;
  final int iconIndex;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final HabitColorRamp ramp = context.habitRampFor(hue);

    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: ramp.weakest,
        borderRadius: AppRadii.pillAll,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(AppHabitIcons.at(iconIndex), size: 16, color: ramp.accent),
          const SizedBox(width: AppSpacing.xs),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: text.labelLarge?.copyWith(
              color: palette.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
