import 'package:flutter/material.dart';

import '../design/design.dart';

/// The app's one dialog presentation.
///
/// Material's `showDialog` brings its own transition, barrier colour and radius,
/// and gives you no say in the motion. This uses `showGeneralDialog` so the
/// entrance is the app's own: a short scale from 0.94 with a fade, on the app's
/// entry curve. Fast enough to feel like a response, slow enough to read as a
/// surface arriving rather than appearing.
///
/// Reduced motion collapses the transition to nothing — the dialog still appears
/// instantly, it just stops moving, because a modal that fades is not more usable
/// than a modal that does not.
Future<T?> showAppDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) {
  final AppPalette palette = context.palette;
  final bool reducedMotion = MediaQuery.disableAnimationsOf(context);

  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel:
        MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: palette.scrim,
    transitionDuration: reducedMotion ? Duration.zero : AppDurations.base,
    pageBuilder:
        (
          BuildContext context,
          Animation<double> animation,
          Animation<double> secondaryAnimation,
        ) => builder(context),
    transitionBuilder:
        (
          BuildContext context,
          Animation<double> animation,
          Animation<double> secondaryAnimation,
          Widget child,
        ) {
          if (reducedMotion) {
            return child;
          }
          final Animation<double> curved = CurvedAnimation(
            parent: animation,
            curve: AppCurves.enter,
            reverseCurve: AppCurves.exit,
          );
          return FadeTransition(
            opacity: curved,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.94, end: 1).animate(curved),
              child: child,
            ),
          );
        },
  );
}

/// The panel a dialog is built from.
///
/// One place decides the radius, the elevation, the maximum width and the outer
/// inset, so no dialog can drift from the others. `maxWidth` matters on a tablet:
/// a confirmation stretched to 1200dp is not a confirmation, it is a page.
class AppDialog extends StatelessWidget {
  const AppDialog({super.key, required this.child, this.maxWidth = 400});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: palette.surfaceElevated,
              borderRadius: AppRadii.xlAll,
              border: Border.all(
                color: palette.border,
                width: AppSizes.hairline,
              ),
              boxShadow: AppShadows.modal,
            ),
            // A transparent Material so a TextField or a ripple inside a dialog has an
            // ancestor. It paints nothing, so the panel stays ours.
            child: Material(
              type: MaterialType.transparency,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
