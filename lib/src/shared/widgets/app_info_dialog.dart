import 'package:flutter/material.dart';

import '../content/app_strings.dart';
import '../design/design.dart';
import './app_button.dart';
import './app_dialog.dart';

/// Explains something the app decided for you.
///
/// A metric without an explanation is a number you stop trusting. This is the dialog for
/// "what does this mean" — as opposed to [AppConfirmDialog], which is for "are you sure".
/// The distinction matters: one asks a question, this one answers one.
class AppInfoDialog extends StatelessWidget {
  const AppInfoDialog({
    super.key,
    required this.title,
    required this.paragraphs,
    this.footnote,
    this.dismissLabel,
  });

  final String title;

  /// One string per paragraph. Rendered with real spacing between them, because a wall
  /// of text is a wall of text.
  final List<String> paragraphs;

  /// A single quieter line at the end — the "and by the way".
  final String? footnote;

  final String? dismissLabel;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return AppDialog(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(title, style: text.titleLarge),
          const SizedBox(height: AppSpacing.md),
          for (final String paragraph in paragraphs)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: Text(
                paragraph,
                style: text.bodyMedium?.copyWith(
                  color: palette.onSurfaceMuted,
                ),
              ),
            ),
          if (footnote != null)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: Text(
                footnote!,
                style: text.bodySmall?.copyWith(
                  color: palette.onSurfaceMuted,
                ),
              ),
            ),
          const SizedBox(height: AppSpacing.xs),
          AppButton(
            label: dismissLabel ?? AppStrings.gotIt,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}

/// Shows [AppInfoDialog].
Future<void> showAppInfoDialog({
  required BuildContext context,
  required String title,
  required List<String> paragraphs,
  String? footnote,
}) => showAppDialog<void>(
  context: context,
  builder: (BuildContext context) => AppInfoDialog(
    title: title,
    paragraphs: paragraphs,
    footnote: footnote,
  ),
);
