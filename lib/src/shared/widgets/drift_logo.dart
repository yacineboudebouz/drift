import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../content/app_strings.dart';

/// The Drift mark: three ascending pastel bars on the brand blue squircle.
///
/// One source (`assets/branding/drift_logo.svg`) for the launcher icon and
/// every in-app appearance, so the mark on a shared card is pixel-identical
/// to the icon on the home screen.
class DriftLogo extends StatelessWidget {
  const DriftLogo({super.key, this.size = 24});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      'assets/branding/drift_logo.svg',
      width: size,
      height: size,
      semanticsLabel: AppStrings.appName,
    );
  }
}
