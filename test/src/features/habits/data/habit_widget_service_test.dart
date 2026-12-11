import 'package:drift_app/src/features/habits/data/services/habit_widget_service.dart';
import 'package:drift_app/src/features/habits/domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

import '../domain/habit_fixture.dart';

/// The pure half of the widget service: what it shows, in what order.
void main() {
  const Day today = Day(2026, 12, 10);
  const DayAgendaBuilder builder = DayAgendaBuilder();

  DayAgenda agendaFor({
    required List<Habit> habits,
    Map<String, Map<Day, DayLog>> logs = const <String, Map<Day, DayLog>>{},
  }) => builder.build(habits: habits, logsByHabit: logs, day: today);

  group('ordering', () {
    test('habits still outstanding come first', () {
      final DayAgenda agenda = agendaFor(
        habits: <Habit>[
          aHabit(id: 'done', title: 'Done'),
          aHabit(id: 'todo', title: 'To do'),
        ],
        logs: <String, Map<Day, DayLog>>{
          'done': logsOf(<Day, DayLog>{today: ticked}),
        },
      );
      expect(
        HabitWidgetService.orderedForWidget(agenda)
            .map((HabitDayEntry e) => e.habit.id)
            .toList(),
        <String>['todo', 'done'],
      );
    });

    test('a finished day keeps the display order', () {
      final DayAgenda agenda = agendaFor(
        habits: <Habit>[aHabit(id: 'a', title: 'A'), aHabit(id: 'b', title: 'B')],
        logs: <String, Map<Day, DayLog>>{
          'a': logsOf(<Day, DayLog>{today: ticked}),
          'b': logsOf(<Day, DayLog>{today: ticked}),
        },
      );
      expect(
        HabitWidgetService.orderedForWidget(agenda)
            .map((HabitDayEntry e) => e.habit.id)
            .toList(),
        <String>['a', 'b'],
      );
    });
  });

  group('title', () {
    test('says how much of the day is done', () {
      final DayAgenda agenda = agendaFor(
        habits: <Habit>[aHabit(id: 'a'), aHabit(id: 'b')],
        logs: <String, Map<Day, DayLog>>{
          'a': logsOf(<Day, DayLog>{today: ticked}),
        },
      );
      expect(HabitWidgetService.titleFor(agenda), '1 of 2 done');
    });

    test('says so when nothing is due', () {
      expect(
        HabitWidgetService.titleFor(
          DayAgenda.empty(today),
        ),
        'Nothing due',
      );
    });

    test('a day of only quit habits is not "0 of 0"', () {
      final DayAgenda agenda = agendaFor(
        habits: <Habit>[aHabit(type: HabitType.quit)],
      );
      expect(HabitWidgetService.titleFor(agenda), 'Nothing due');
    });
  });
}
