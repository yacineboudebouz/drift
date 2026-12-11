import 'dart:io';
import 'dart:typed_data' show ByteData;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../providers/today_provider.dart';
import '../../../shared/content/app_dates.dart';
import '../../../shared/content/app_strings.dart';
import '../../../shared/design/design.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_dialog.dart';
import '../../../shared/widgets/app_pill.dart';
import '../../../shared/widgets/app_text_action.dart';
import '../domain/domain.dart';
import 'day_agenda_provider.dart';

/// A month or a year as an image.
///
/// The card is deliberately **not** fitted to a fixed box. It is as tall as its content:
/// a card for two habits should be two rows tall, not a two-row chart marooned in empty
/// space. Share sheets crop, they do not letterbox.
class ShareCardScreen extends ConsumerStatefulWidget {
  const ShareCardScreen({super.key});

  @override
  ConsumerState<ShareCardScreen> createState() => _ShareCardScreenState();
}

class _ShareCardScreenState extends ConsumerState<ShareCardScreen> {
  final GlobalKey _boundary = GlobalKey();

  ShareCardPeriod _period = ShareCardPeriod.month;
  Color? _background;
  Set<String>? _selectedIds;

  /// The month being shown, as its first day.
  Day? _month;

  bool _isSharing = false;
  String? _error;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final Day today = ref.watch(todayProvider);
    _month ??= Day(today.year, today.month, 1);

    final List<Habit> habits =
        ref.watch(activeHabitsProvider).value ?? const <Habit>[];
    final Map<String, Map<Day, DayLog>> logs = <String, Map<Day, DayLog>>{
      for (final HabitDayEntry entry
          in ref.watch(dayAgendaProvider).value?.entries ??
              const <HabitDayEntry>[])
        entry.habit.id: entry.history,
    };

    _selectedIds ??= habits.map((Habit habit) => habit.id).toSet();
    final List<Habit> chosen = habits
        .where((Habit habit) => _selectedIds!.contains(habit.id))
        .toList(growable: false);

    final ShareCardData card = ShareCardRules.build(
      habits: chosen,
      logsByHabit: logs,
      month: _month!,
      period: _period,
    );

    return Scaffold(
      backgroundColor: palette.background,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            ShareCardHeader(
              onClose: () => Navigator.of(context).pop(),
              onPrevious: _period == ShareCardPeriod.month
                  ? () => setState(() => _month = _shiftMonth(-1))
                  : null,
              // Forward stops at the current month: a card about a month that has not
              // happened would be a grid of nothing.
              onNext:
                  _period == ShareCardPeriod.month &&
                      !_shiftMonth(1).isAfter(
                        Day(today.year, today.month, 1),
                      )
                  ? () => setState(() => _month = _shiftMonth(1))
                  : null,
              label: _period == ShareCardPeriod.month
                  ? '${AppDates.monthLong(_month!)} ${_month!.year}'
                  : '${_month!.year}',
            ),
            Expanded(
              child: card.isEmpty || !card.hasActivity
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.xl),
                        child: Text(
                          AppStrings.shareCardEmpty,
                          textAlign: TextAlign.center,
                          style: text.bodyMedium?.copyWith(
                            color: palette.onSurfaceMuted,
                          ),
                        ),
                      ),
                    )
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Center(
                        child: RepaintBoundary(
                          key: _boundary,
                          child: ShareCardView(
                            card: card,
                            period: _period,
                            background: _background,
                          ),
                        ),
                      ),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      AppPill(
                        label: AppStrings.sharePeriodMonth,
                        isSelected: _period == ShareCardPeriod.month,
                        onTap: () => setState(() {
                          _period = ShareCardPeriod.month;
                        }),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      AppPill(
                        label: AppStrings.sharePeriodYear,
                        isSelected: _period == ShareCardPeriod.year,
                        onTap: () => setState(() {
                          _period = ShareCardPeriod.year;
                        }),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      AppPill(
                        label: AppStrings.shareHabits(chosen.length),
                        onTap: habits.isEmpty
                            ? null
                            : () => _pickHabits(context, habits),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  CardColourRow(
                    selected: _background,
                    onSelected: (Color? colour) =>
                        setState(() => _background = colour),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (_error != null) ...<Widget>[
                    Text(
                      _error!,
                      style: text.bodySmall?.copyWith(color: palette.danger),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                  AppButton(
                    label: AppStrings.share,
                    isBusy: _isSharing,
                    onPressed: card.hasActivity ? _share : null,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Day _shiftMonth(int delta) {
    final Day base = _month!;
    return Day(base.year, base.month + delta, 1);
  }

  Future<void> _pickHabits(BuildContext context, List<Habit> habits) async {
    final Set<String>? picked = await showAppDialog<Set<String>>(
      context: context,
      builder: (BuildContext context) => HabitPickerDialog(
        habits: habits,
        selected: _selectedIds ?? <String>{},
      ),
    );
    if (picked == null || !mounted) {
      return;
    }
    setState(() => _selectedIds = picked);
  }

  Future<void> _share() async {
    if (_isSharing) {
      return;
    }
    setState(() {
      _isSharing = true;
      _error = null;
    });
    try {
      final RenderRepaintBoundary? boundary =
          _boundary.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary == null) {
        throw StateError('no boundary');
      }
      // 3× for a share sheet: at 1× the text is soft on a high-density display.
      final ui.Image image = await boundary.toImage(pixelRatio: 3);
      final ByteData? bytes = await image.toByteData(
        format: ui.ImageByteFormat.png,
      );
      if (bytes == null) {
        throw StateError('no png');
      }

      final Directory temp = await getTemporaryDirectory();
      final File file = File('${temp.path}/drift-card.png');
      await file.writeAsBytes(bytes.buffer.asUint8List(), flush: true);

      await SharePlus.instance.share(
        ShareParams(
          files: <XFile>[XFile(file.path)],
          subject: AppStrings.shareCard,
        ),
      );
    } on Object catch (error) {
      if (mounted) {
        setState(() => _error = AppStrings.shareFailed);
      }
      debugPrint('SHARE_CARD_FAILED: $error');
    } finally {
      if (mounted) {
        setState(() => _isSharing = false);
      }
    }
  }
}

/// The image itself: a month grid, or a year in the GitHub shape.
class ShareCardView extends StatelessWidget {
  const ShareCardView({
    super.key,
    required this.card,
    required this.period,
    this.background,
  });

  final ShareCardData card;
  final ShareCardPeriod period;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme theme = Theme.of(context).textTheme;

    // Text and rules follow the card, not the app: a bone card with dark-app text would be
    // unreadable, and the card has to stand on its own once shared.
    final Color fill = background ?? palette.background;
    final bool isLight =
        ThemeData.estimateBrightnessForColor(fill) == Brightness.light;
    final Color ink = isLight
        ? const Color(0xFF0D0F11)
        : const Color(0xFFECEEF1);
    final Color muted =
        isLight ? const Color(0xFF5C636B) : const Color(0xFF9BA3AD);
    final TextTheme text = theme.apply(bodyColor: ink, displayColor: ink);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: fill,
        borderRadius: AppRadii.xlAll,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Text(
                  card.isYear
                      ? '${card.year}'
                      : AppDates.monthLong(Day(card.year, card.month, 1)),
                  style: text.titleLarge,
                ),
                if (!card.isYear)
                  Padding(
                    padding: const EdgeInsets.only(left: AppSpacing.sm),
                    child: Text(
                      '${card.year}',
                      style: text.bodySmall?.copyWith(color: muted),
                    ),
                  ),
                const Spacer(),
                Text(
                  AppStrings.appName,
                  style: text.labelSmall?.copyWith(color: muted),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            if (card.isYear)
              YearGrid(card: card, ink: ink, muted: muted)
            else
              MonthGrid(card: card, muted: muted, ink: ink),
            const SizedBox(height: AppSpacing.md),
            Text(
              AppStrings.shareCardFooter(card.habitCount),
              style: text.bodySmall?.copyWith(color: muted),
            ),
          ],
        ),
      ),
    );
  }
}

/// One square per day of the month, one row per habit.
///
/// The row is as wide as the month is long: a 31-day month has 31 squares, February has 28
/// or 29. Padding the short months with blanks would be a lie about how many days there
/// were.
class MonthGrid extends StatelessWidget {
  const MonthGrid({
    super.key,
    required this.card,
    required this.muted,
    required this.ink,
  });

  final ShareCardData card;
  final Color muted;

  /// The card's own ink, so an empty day is visible on graphite *and* on bone. The app's
  /// sunken background is only right for one of those.
  final Color ink;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (final ShareCardRow row in card.rows)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Row(
              children: <Widget>[
                SizedBox(
                  width: 92,
                  child: Text(
                    row.title,
                    style: theme.textTheme.bodySmall?.copyWith(color: muted),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                for (final double intensity in row.intensities)
                  Padding(
                    padding: const EdgeInsets.only(right: 3),
                    child: SizedBox(
                      width: 12,
                      height: 12,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: intensity <= 0
                              ? ink.withValues(alpha: 0.14)
                              : context.habitRampFor(row.hue).stepAt(
                                  (intensity *
                                              context
                                                  .habitRampFor(row.hue)
                                                  .length)
                                          .ceil()
                                          .clamp(
                                            1,
                                            context.habitRampFor(row.hue).length,
                                          ) -
                                      1,
                                ),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// The year, in the shape everyone already knows how to read.
///
/// Weeks are columns, weekdays are rows, and each cell is how much of that day's habits
/// were done. Neutral ink rather than a hue: the cell is an aggregate across habits, so it
/// does not belong to any one of them.
class YearGrid extends StatelessWidget {
  const YearGrid({
    super.key,
    required this.card,
    required this.ink,
    required this.muted,
  });

  final ShareCardData card;
  final Color ink;
  final Color muted;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    const double cell = 9;
    const double gap = 3;

    final List<int> header = ShareCardRules.weekdayHeader(card.yearStart);
    final Day firstColumn = card.yearStart.startOfWeek(header.first);
    final int columns = ShareCardRules.yearWeekColumns(
      card.yearStart,
      weekStartDay: header.first,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        // Weekday rows, named on the left like GitHub does.
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            SizedBox(
              width: 26,
              child: Column(
                children: <Widget>[
                  for (int row = 0; row < 7; row++)
                    SizedBox(
                      height: cell + gap,
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: Text(
                          // Only alternate days are labelled; seven labels is noise.
                          row.isEven
                              ? AppDates.weekdayLetter(header[row])
                              : '',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: muted,
                            fontSize: 8,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                for (int row = 0; row < 7; row++)
                  Row(
                    children: <Widget>[
                      for (int column = 0; column < columns; column++)
                        Padding(
                          padding: const EdgeInsets.only(right: gap),
                          child: SizedBox(
                            width: cell,
                            height: cell,
                            child: _cell(
                              firstColumn.addDays(column * 7 + row),
                              ink,
                            ),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  Widget _cell(Day day, Color ink) {
    // Days outside the year are blank, not empty — a card should not imply a score for
    // last December.
    if (day.year != card.year) {
      return const SizedBox.shrink();
    }
    final int index = day.daysSince(card.yearStart);
    if (index < 0 || index >= card.yearIntensities.length) {
      return const SizedBox.shrink();
    }
    final double intensity = card.yearIntensities[index];

    return DecoratedBox(
      decoration: BoxDecoration(
        color: intensity <= 0
            ? ink.withValues(alpha: 0.08)
            : ink.withValues(alpha: 0.25 + 0.75 * intensity),
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}

/// Background choices for the card.
class CardColourRow extends StatelessWidget {
  const CardColourRow({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final Color? selected;
  final ValueChanged<Color?> onSelected;

  static const List<Color?> _options = <Color?>[
    null,
    Color(0xFF0E1013),
    Color(0xFF1B1F25),
    Color(0xFF2A2F36),
    Color(0xFFF2F3F1),
    Color(0xFFE9EBE8),
  ];

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        for (final Color? option in _options)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            child: Semantics(
              button: true,
              selected: option == selected,
              label: option == null ? 'App background' : 'Background',
              excludeSemantics: true,
              child: GestureDetector(
                onTap: () => onSelected(option),
                behavior: HitTestBehavior.opaque,
                child: Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: option ?? palette.background,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: option == selected
                          ? palette.onSurface
                          : palette.border,
                      width: option == selected
                          ? AppSizes.borderStrong
                          : AppSizes.hairline,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class ShareCardHeader extends StatelessWidget {
  const ShareCardHeader({
    super.key,
    required this.onClose,
    required this.label,
    this.onPrevious,
    this.onNext,
  });

  final VoidCallback onClose;
  final String label;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.sm,
        AppSpacing.sm,
        AppSpacing.lg,
        0,
      ),
      child: Row(
        children: <Widget>[
          Semantics(
            button: true,
            label: 'Back',
            excludeSemantics: true,
            child: GestureDetector(
              onTap: onClose,
              behavior: HitTestBehavior.opaque,
              child: SizedBox(
                width: AppSizes.tapTarget,
                height: AppSizes.tapTarget,
                child: Icon(AppIcons.back, color: palette.onSurface),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  AppStrings.shareCard,
                  style: text.labelSmall?.copyWith(
                    color: palette.onSurfaceMuted,
                  ),
                ),
                Text(label, style: text.titleLarge),
              ],
            ),
          ),
          AppTextAction(
            label: AppStrings.previous,
            onPressed: onPrevious,
          ),
          AppTextAction(label: AppStrings.next, onPressed: onNext),
        ],
      ),
    );
  }
}

/// Which habits go on the card.
class HabitPickerDialog extends StatefulWidget {
  const HabitPickerDialog({
    super.key,
    required this.habits,
    required this.selected,
  });

  final List<Habit> habits;
  final Set<String> selected;

  @override
  State<HabitPickerDialog> createState() => _HabitPickerDialogState();
}

class _HabitPickerDialogState extends State<HabitPickerDialog> {
  late final Set<String> _chosen = <String>{...widget.selected};

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return AppDialog(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(AppStrings.shareChooseHabits, style: text.titleLarge),
          const SizedBox(height: AppSpacing.sm),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 320),
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: widget.habits.length,
              itemBuilder: (BuildContext context, int index) {
                final Habit habit = widget.habits[index];
                final bool isChosen = _chosen.contains(habit.id);
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() {
                    if (!_chosen.remove(habit.id)) {
                      _chosen.add(habit.id);
                    }
                  }),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.sm,
                    ),
                    child: Row(
                      children: <Widget>[
                        Icon(
                          isChosen
                              ? Icons.check_box_rounded
                              : Icons.check_box_outline_blank_rounded,
                          size: AppSizes.iconMd,
                          color: isChosen
                              ? context.habitRampFor(habit.hue).accent
                              : palette.onSurfaceMuted,
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Text(
                            habit.title,
                            style: text.bodyMedium,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: <Widget>[
              AppTextAction(
                label: AppStrings.cancel,
                onPressed: () => Navigator.of(context).pop(),
              ),
              const Spacer(),
              AppButton(
                label: AppStrings.gotIt,
                expand: false,
                onPressed: () => Navigator.of(context).pop(_chosen),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
