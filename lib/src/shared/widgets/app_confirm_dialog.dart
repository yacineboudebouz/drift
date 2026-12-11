import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../content/app_strings.dart';
import '../design/design.dart';
import './app_button.dart';
import './app_dialog.dart';

/// Asks before something irreversible, in the app's own voice.
///
/// The shape is deliberate:
///
/// * **Cancel is quiet, the destructive action is filled.** A ghost button recedes
///   next to a `danger` fill, so the safe answer is the easy one without resorting
///   to a hidden or delayed control.
/// * **The consequence is stated,** not hinted at. "Its history goes with it" is
///   the whole point of asking — and because the words already carry the warning,
///   there is no warning glyph above them. An exclamation in a circle is a sticker;
///   it adds alarm without adding information.
/// * **One haptic, on commitment.** Not on opening, not on hovering — the press that
///   actually destroys something is the moment that deserves a physical
///   acknowledgement. This is the only haptic in the app.
class AppConfirmDialog extends StatelessWidget {
  const AppConfirmDialog({
    super.key,
    required this.title,
    required this.body,
    required this.confirmLabel,
    this.cancelLabel,
    this.isDestructive = false,
  });

  final String title;
  final String body;
  final String confirmLabel;
  final String? cancelLabel;
  final bool isDestructive;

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
          const SizedBox(height: AppSpacing.sm),
          Text(
            body,
            style: text.bodyMedium?.copyWith(color: palette.onSurfaceMuted),
          ),
          const SizedBox(height: AppSpacing.xl),
          Row(
            children: <Widget>[
              Expanded(
                child: AppButton(
                  label: cancelLabel ?? AppStrings.cancel,
                  tone: AppButtonTone.ghost,
                  onPressed: () => Navigator.of(context).pop(false),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: AppButton(
                  label: confirmLabel,
                  tone: isDestructive
                      ? AppButtonTone.danger
                      : AppButtonTone.primary,
                  onPressed: () {
                    if (isDestructive) {
                      HapticFeedback.mediumImpact();
                    }
                    Navigator.of(context).pop(true);
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Shows [AppConfirmDialog] and reports the answer.
///
/// A bool rather than a nullable bool: dismissing the dialog by tapping away is a
/// "no", and every caller would otherwise have to write `?? false`. One place
/// decides that, here.
Future<bool> showAppConfirmDialog({
  required BuildContext context,
  required String title,
  required String body,
  required String confirmLabel,
  String? cancelLabel,
  bool isDestructive = false,
}) async {
  final bool? answer = await showAppDialog<bool>(
    context: context,
    builder: (BuildContext context) => AppConfirmDialog(
      title: title,
      body: body,
      confirmLabel: confirmLabel,
      cancelLabel: cancelLabel ?? AppStrings.cancel,
      isDestructive: isDestructive,
    ),
  );
  return answer ?? false;
}
