import 'package:flutter/material.dart';

import '../../../../shared/design/design.dart';
import '../../../../shared/widgets/app_skeleton.dart';
import '../../../../shared/widgets/app_surface.dart';

/// A habit row's shape, with nothing in it.
///
/// Mirrors the real row — spine, two lines of text, action, grid — so the content
/// drops into place without the list jumping. The spine is part of the skeleton
/// for the same reason: the left edge is where the colour lands.
class HabitCardSkeleton extends StatelessWidget {
  const HabitCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: AppRadii.lgAll,
      child: Stack(
        children: <Widget>[
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: 3,
            child: ColoredBox(color: context.palette.border),
          ),
          const AppSurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          AppSkeleton(width: 132, height: 14),
                          SizedBox(height: AppSpacing.sm),
                          AppSkeleton(width: 84, height: 10),
                        ],
                      ),
                    ),
                    SizedBox(width: AppSpacing.sm),
                    AppSkeleton(width: 36, height: 36, radius: 18),
                  ],
                ),
                SizedBox(height: AppSpacing.md),
                AppSkeleton(height: 84, radius: AppRadii.sm),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
