import 'package:flutter/material.dart';

import '../../../../shared/design/design.dart';

/// A supporting figure: a word and a number on one line.
///
/// Deliberately not a tile. Three identical boxes with a number over a label is
/// the default way to show three facts, and it makes a hierarchy out of three
/// things that are not equal — your current streak is the headline, your best
/// streak and your score are footnotes. So they are typeset as footnotes.
class StatFact extends StatelessWidget {
  const StatFact({
    super.key,
    required this.label,
    required this.value,
    this.valueColour,
  });

  final String label;

  /// Already formatted — a percentage, a count, or "—". Never a raw number the
  /// widget formats itself.
  final String value;

  final Color? valueColour;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Semantics(
      label: '$label $value',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            label,
            style: text.bodySmall?.copyWith(color: palette.onSurfaceMuted),
            maxLines: 1,
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            value,
            style: text.bodyLarge?.copyWith(color: valueColour),
            maxLines: 1,
          ),
        ],
      ),
    );
  }
}
