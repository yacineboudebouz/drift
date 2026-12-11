import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../providers/today_provider.dart';
import '../../../../shared/models/day.dart';
import './today_state.dart';

part 'today_holder.g.dart';

/// The single writer of the home screen's state.
///
/// Every mutation goes through `copyWith`, so there is exactly one owner of
/// "which day am I looking at" and no widget can drift out of agreement with
/// another.
@riverpod
class TodayHolder extends _$TodayHolder {
  @override
  TodayState build() {
    // Watching `today` means the holder resets to the new day at midnight
    // instead of leaving the user stuck on yesterday.
    return TodayState(selectedDay: ref.watch(todayProvider));
  }

  /// Views a particular day, from the week ring or the calendar.
  void selectDay(Day day) {
    if (day == state.selectedDay) {
      return;
    }
    state = state.copyWith(selectedDay: day);
  }

  /// Steps [days] forward or back, for the ring's swipe gestures.
  void shiftDay(int days) {
    if (days == 0) {
      return;
    }
    state = state.copyWith(selectedDay: state.selectedDay.addDays(days));
  }

  /// Returns to the real today.
  void showToday() => selectDay(ref.read(todayProvider));

  void setLayout(HomeLayout layout) {
    if (layout == state.layout) {
      return;
    }
    state = state.copyWith(layout: layout);
  }

  /// Steps through list → grid → agenda, for a single control.
  void cycleLayout() {
    final int next = (state.layout.index + 1) % HomeLayout.values.length;
    setLayout(HomeLayout.values[next]);
  }

  void setFilter(HabitFilter filter) {
    if (filter == state.filter) {
      return;
    }
    state = state.copyWith(filter: filter);
  }
}
