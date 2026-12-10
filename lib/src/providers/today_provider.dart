import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../shared/models/day.dart';

part 'today_provider.g.dart';

/// The current calendar day.
///
/// App-wide rather than per-screen, because "today" is the anchor every habit
/// streak is measured against — two screens disagreeing about what day it is
/// would be a bug nobody could reproduce.
///
/// It refreshes itself just after local midnight. Without that, an app left
/// open overnight would keep offering yesterday, and a tap at 00:05 would
/// complete the wrong day.
@riverpod
Day today(Ref ref) {
  final DateTime now = DateTime.now();
  final DateTime nextDay = DateTime(now.year, now.month, now.day + 1);
  // One second past midnight, so a slightly-early timer cannot re-resolve to
  // the same day and schedule itself again for zero seconds.
  final Duration untilNextDay =
      nextDay.difference(now) + const Duration(seconds: 1);
  final Timer timer = Timer(untilNextDay, ref.invalidateSelf);
  ref.onDispose(timer.cancel);
  return Day.of(now);
}
