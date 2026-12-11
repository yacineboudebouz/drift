import 'dart:io';
import 'dart:typed_data' show ByteData;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../providers/today_provider.dart';
import '../../../../shared/content/app_dates.dart';
import '../../../../shared/content/app_strings.dart';
import '../../../../shared/design/design.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_dialog.dart';
import '../../../../shared/widgets/app_text_action.dart';
import '../../domain/domain.dart';
import '../providers/day_agenda_provider.dart';
import '../providers/habit_history_provider.dart';

/// Share Progress, laid out the way the reference app does it.
///
/// A coloured **plate** with a card inside it, and three rows of controls under the preview:
/// period and month navigator, habit selection and aspect, light/dark and plate colour. The
/// card is a dense table — a weekday column, day numbers, then one row of small squares per
/// habit — because that is what makes a month's worth of data readable at share size.
class ShareCardScreen extends ConsumerStatefulWidget {
  const ShareCardScreen({super.key});

  @override
  ConsumerState<ShareCardScreen> createState() => _ShareCardScreenState();
}

class _ShareCardScreenState extends ConsumerState<ShareCardScreen> {
  final GlobalKey _boundary = GlobalKey();

  ShareCardPeriod _period = ShareCardPeriod.month;
  CardShape _shape = CardShape.fit;
  bool _isLightCard = true;
  int _plateIndex = 0;
  Set<String>? _selectedIds;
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
          in ref.watch(dayAgendaProvider)?.entries ??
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
              title: AppStrings.shareProgress,
            ),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.md,
                  ),
                  child: card.habitCount == 0
                      ? Text(
                          AppStrings.shareCardEmpty,
                          textAlign: TextAlign.center,
                          style: text.bodyMedium?.copyWith(
                            color: palette.onSurfaceMuted,
                          ),
                        )
                      : CardShapeBox(
                          shape: _shape,
                          child: RepaintBoundary(
                            key: _boundary,
                            child: ShareProgressCard(
                              card: card,
                              period: _period,
                              plate: SharePlate.colours[_plateIndex],
                              isLightCard: _isLightCard,
                            ),
                          ),
                        ),
                ),
              ),
            ),
            ShareControls(
              period: _period,
              shape: _shape,
              isLightCard: _isLightCard,
              plateIndex: _plateIndex,
              monthLabel: _period == ShareCardPeriod.month
                  ? '${AppDates.monthShort(_month!)} ${_month!.year}'
                  : '${_month!.year}',
              habitCount: chosen.length,
              canGoForward: !_shiftMonth(1).isAfter(Day(today.year, today.month, 1)),
              isSharing: _isSharing,
              canShare: card.hasActivity,
              error: _error,
              onPreviousMonth: () => setState(() => _month = _shiftMonth(-1)),
              onNextMonth: () => setState(() => _month = _shiftMonth(1)),
              onPeriod: (ShareCardPeriod period) =>
                  setState(() => _period = period),
              onShape: (CardShape shape) => setState(() => _shape = shape),
              onToggleLight: () => setState(() => _isLightCard = !_isLightCard),
              onPlate: (int index) => setState(() => _plateIndex = index),
              onHabits: habits.isEmpty
                  ? null
                  : () => _pickHabits(context, habits),
              onShare: _share,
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
      builder: (BuildContext context) =>
          HabitPickerDialog(habits: habits, selected: _selectedIds ?? <String>{}),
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
          subject: AppStrings.shareProgress,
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

/// The plate colours, in the reference's order: default, blue, green, pink, grey, white, black.
abstract final class SharePlate {
  static const List<Color?> colours = <Color?>[
    null,
    Color(0xFF2F81F7),
    Color(0xFF3FB950),
    Color(0xFFF0468C),
    Color(0xFF8B949E),
    Color(0xFFFFFFFF),
    Color(0xFF11151A),
  ];
}

/// What the card is shaped like. `fit` wraps the content, like the reference default.
enum CardShape {
  fit('Fit'),
  portrait('9:16'),
  square('1:1');

  const CardShape(this.label);

  final String label;

  double? get ratio => switch (this) {
    CardShape.fit => null,
    CardShape.portrait => 9 / 16,
    CardShape.square => 1,
  };
}

/// Applies the aspect choice, or lets the card size itself.
class CardShapeBox extends StatelessWidget {
  const CardShapeBox({super.key, required this.shape, required this.child});

  final CardShape shape;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final double? ratio = shape.ratio;
    if (ratio == null) {
      return child;
    }
    return AspectRatio(aspectRatio: ratio, child: child);
  }
}

/// The image: a plate, and a card inside it.
class ShareProgressCard extends StatelessWidget {
  const ShareProgressCard({
    super.key,
    required this.card,
    required this.period,
    required this.plate,
    required this.isLightCard,
  });

  final ShareCardData card;
  final ShareCardPeriod period;
  final Color? plate;
  final bool isLightCard;

  @override
  Widget build(BuildContext context) {
    final Color plateColour = plate ?? const Color(0xFF5C7C88);
    final Color cardColour = isLightCard
        ? const Color(0xFFFFFFFF)
        : const Color(0xFF15181D);
    final Color ink = isLightCard
        ? const Color(0xFF0D0F11)
        : const Color(0xFFECEEF1);
    final Color muted = isLightCard
        ? const Color(0xFF8A9199)
        : const Color(0xFF7B838D);

    final Day month = Day(card.year, card.month, 1);

    return Container(
      color: plateColour,
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Container(
        decoration: BoxDecoration(
          color: cardColour,
          borderRadius: BorderRadius.circular(12),
        ),
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            if (card.isYear)
              // Year: brand left, year right. The month card puts the month first because
              // the month is the subject; a year card has no name to lead with.
              Row(
                children: <Widget>[
                  ShareBrandMark(ink: ink),
                  const Spacer(),
                  Text(
                    '${card.year}',
                    style: TextStyle(
                      color: ink,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                ],
              )
            else
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    AppDates.monthLong(month),
                    style: TextStyle(
                      color: ink,
                      fontSize: 26,
                      height: 1.05,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.8,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(left: 3, top: 3),
                    child: Text(
                      "'${card.year % 100}",
                      style: TextStyle(
                        color: muted,
                        fontSize: 15,
                        height: 1.05,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const Spacer(),
                  ShareBrandMark(ink: ink),
                ],
              ),
            if (card.isYear)
              for (final ShareCardRow row in card.rows)
                Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: YearHabitBlock(
                    row: row,
                    windowStart: card.windowStart,
                    windowEnd: card.windowEnd,
                    ink: ink,
                    muted: muted,
                  ),
                )
            else ...<Widget>[
              const SizedBox(height: 12),
              // The header column is 64 wide in every row, so the day numbers sit over the
              // cells instead of over the habit names.
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  SizedBox(
                    width: 64,
                    child: Text(
                      AppStrings.habitsColumn.toUpperCase(),
                      style: TextStyle(
                        color: muted,
                        fontSize: 6.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                  Expanded(
                    child: DayNumberHeader(card: card, muted: muted),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              for (final ShareCardRow row in card.rows)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: ShareCardHabitRow(row: row, muted: muted),
                ),
            ],
            const SizedBox(height: 6),
          ],
        ),
      ),
    );
  }
}

/// The brand mark, top-right of the card.
class ShareBrandMark extends StatelessWidget {
  const ShareBrandMark({super.key, required this.ink});

  final Color ink;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 12,
          height: 12,
          decoration: const BoxDecoration(
            color: Color(0xFFF5D33A),
            // The card's brand mark, not a status dot.
            // unslop-anything-ignore status-dot
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.check_rounded,
            size: 9,
            color: Color(0xFF0D0F11),
          ),
        ),
        const SizedBox(width: 3),
        Text(
          AppStrings.appName,
          style: TextStyle(
            color: ink,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.2,
          ),
        ),
      ],
    );
  }
}

/// Weekday letters over day numbers, one per day of the month.
class DayNumberHeader extends StatelessWidget {
  const DayNumberHeader({
    super.key,
    required this.card,
    required this.muted,
  });

  final ShareCardData card;
  final Color muted;

  @override
  Widget build(BuildContext context) {
    final Day first = Day(card.year, card.month, 1);
    return Column(
      children: <Widget>[
        Row(
          children: <Widget>[
            for (int index = 0; index < card.daysInMonth; index++)
              Expanded(
                child: Center(
                  child: Text(
                    AppDates.weekdayLetter(first.addDays(index).weekday),
                    style: TextStyle(color: muted, fontSize: 5.5),
                  ),
                ),
              ),
          ],
        ),
        Row(
          children: <Widget>[
            for (int index = 0; index < card.daysInMonth; index++)
              Expanded(
                child: Center(
                  child: Text(
                    '${index + 1}',
                    style: TextStyle(color: muted, fontSize: 5.5),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// One habit: its name, then a square per day.
class ShareCardHabitRow extends StatelessWidget {
  const ShareCardHabitRow({
    super.key,
    required this.row,
    required this.muted,
  });

  final ShareCardRow row;
  final Color muted;

  @override
  Widget build(BuildContext context) {
    final HabitColorRamp ramp = context.habitRampFor(row.hue);

    return Row(
      children: <Widget>[
        SizedBox(
          width: 64,
          child: Row(
            children: <Widget>[
              // The reference puts this dot before the habit name, and the row's cells
              // carry the same colour, so it is a key rather than decoration.
              Container(
                width: 5,
                height: 5,
                decoration: BoxDecoration(
                  color: ramp.accent,
                  // The reference's own key: the row's cells carry this colour.
                  // unslop-anything-ignore status-dot
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 2),
              Expanded(
                child: Text(
                  row.title,
                  style: TextStyle(color: muted, fontSize: 7),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Row(
            children: <Widget>[
              for (int index = 0; index < row.intensities.length; index++)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 0.6),
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: _colourFor(row, ramp, index),
                          borderRadius: BorderRadius.circular(1.5),
                        ),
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

  Color _colourFor(ShareCardRow row, HabitColorRamp ramp, int index) {
    final double intensity = row.intensities[index];
    if (intensity == ShareCardRow.notStarted) {
      // The habit did not exist yet: present, but barely.
      return ramp.accent.withValues(alpha: 0.05);
    }
    if (intensity <= 0) {
      // The reference leaves a missed day as a faint block rather than nothing, so a row of
      // days is legible even when the habit was missed.
      return ramp.accent.withValues(alpha: 0.18);
    }
    final int step = (intensity * ramp.length).ceil().clamp(1, ramp.length) - 1;
    return ramp.stepAt(step);
  }
}

/// The controls, in the reference's three rows.
class ShareControls extends StatelessWidget {
  const ShareControls({
    super.key,
    required this.period,
    required this.shape,
    required this.isLightCard,
    required this.plateIndex,
    required this.monthLabel,
    required this.habitCount,
    required this.canGoForward,
    required this.isSharing,
    required this.canShare,
    required this.onPreviousMonth,
    required this.onNextMonth,
    required this.onPeriod,
    required this.onShape,
    required this.onToggleLight,
    required this.onPlate,
    required this.onHabits,
    required this.onShare,
    this.error,
  });

  final ShareCardPeriod period;
  final CardShape shape;
  final bool isLightCard;
  final int plateIndex;
  final String monthLabel;
  final int habitCount;
  final bool canGoForward;
  final bool isSharing;
  final bool canShare;
  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;
  final ValueChanged<ShareCardPeriod> onPeriod;
  final ValueChanged<CardShape> onShape;
  final VoidCallback onToggleLight;
  final ValueChanged<int> onPlate;
  final VoidCallback? onHabits;
  final VoidCallback onShare;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.md,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              ControlButton(
                icon: period == ShareCardPeriod.month
                    ? Icons.calendar_view_month_rounded
                    : Icons.calendar_today_rounded,
                label: period == ShareCardPeriod.month
                    ? AppStrings.sharePeriodMonth
                    : AppStrings.sharePeriodYear,
                onPressed: () => onPeriod(
                  period == ShareCardPeriod.month
                      ? ShareCardPeriod.year
                      : ShareCardPeriod.month,
                ),
              ),
              const Spacer(),
              MonthNavigator(
                label: monthLabel,
                onPrevious: onPreviousMonth,
                onNext: canGoForward ? onNextMonth : null,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: <Widget>[
              ControlButton(
                icon: Icons.format_list_bulleted_rounded,
                label: AppStrings.shareHabits(habitCount),
                onPressed: onHabits,
              ),
              const Spacer(),
              for (final CardShape option in CardShape.values) ...<Widget>[
                ShapeButton(
                  label: option.label,
                  isSelected: shape == option,
                  onPressed: () => onShape(option),
                ),
                if (option != CardShape.values.last)
                  const SizedBox(width: AppSpacing.xs),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: <Widget>[
              ControlButton(
                icon: isLightCard
                    ? Icons.light_mode_rounded
                    : Icons.dark_mode_rounded,
                label: AppStrings.shareCardTone,
                onPressed: onToggleLight,
                isSquare: true,
              ),
              const SizedBox(width: AppSpacing.sm),
              for (int index = 0; index < SharePlate.colours.length; index++)
                Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.sm),
                  child: PlateSwatch(
                    colour: SharePlate.colours[index] ??
                        const Color(0xFF5C7C88),
                    isSelected: plateIndex == index,
                    onPressed: () => onPlate(index),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (error != null) ...<Widget>[
            Text(
              error!,
              style: text.bodySmall?.copyWith(color: palette.danger),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          AppButton(
            label: AppStrings.share,
            isBusy: isSharing,
            onPressed: canShare ? onShare : null,
          ),
        ],
      ),
    );
  }
}

/// A dark rounded control with an icon and a label.
class ControlButton extends StatelessWidget {
  const ControlButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.isSquare = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool isSquare;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: onPressed,
        behavior: HitTestBehavior.opaque,
        child: Container(
          height: 44,
          width: isSquare ? 44 : null,
          padding: isSquare
              ? EdgeInsets.zero
              : const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          decoration: BoxDecoration(
            color: palette.surfaceElevated,
            borderRadius: AppRadii.mdAll,
            border: Border.all(color: palette.border, width: AppSizes.hairline),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Icon(icon, size: AppSizes.iconMd, color: palette.onSurface),
              if (!isSquare) ...<Widget>[
                const SizedBox(width: AppSpacing.sm),
                Text(label, style: text.bodyLarge),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// ‹ Dec 2026 ›
class MonthNavigator extends StatelessWidget {
  const MonthNavigator({
    super.key,
    required this.label,
    required this.onPrevious,
    required this.onNext,
  });

  final String label;
  final VoidCallback onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: palette.surfaceElevated,
        borderRadius: AppRadii.mdAll,
        border: Border.all(color: palette.border, width: AppSizes.hairline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          AppTextAction(label: '‹', onPressed: onPrevious),
          Text(label, style: text.titleLarge?.copyWith(fontSize: 18)),
          AppTextAction(label: '›', onPressed: onNext),
        ],
      ),
    );
  }
}

/// Fit / 9:16 / 1:1
class ShapeButton extends StatelessWidget {
  const ShapeButton({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onPressed,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Semantics(
      button: true,
      selected: isSelected,
      child: GestureDetector(
        onTap: onPressed,
        behavior: HitTestBehavior.opaque,
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFF5C7C88) : palette.surfaceElevated,
            borderRadius: AppRadii.mdAll,
            border: Border.all(color: palette.border, width: AppSizes.hairline),
          ),
          child: Text(
            label,
            style: text.bodyLarge?.copyWith(
              color: isSelected ? const Color(0xFF0D0F11) : palette.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}

/// One plate colour.
class PlateSwatch extends StatelessWidget {
  const PlateSwatch({
    super.key,
    required this.colour,
    required this.isSelected,
    required this.onPressed,
  });

  final Color colour;
  final bool isSelected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    return Semantics(
      button: true,
      selected: isSelected,
      label: 'Card colour',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onPressed,
        behavior: HitTestBehavior.opaque,
        // A colour *picker* swatch, not a status dot.
        child: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: colour,
            shape: BoxShape.circle,
            border: Border.all(
              color: isSelected ? palette.onSurface : const Color(0x00000000),
              width: 2,
            ),
          ),
        ),
      ),
    );
  }
}

class ShareCardHeader extends StatelessWidget {
  const ShareCardHeader({super.key, required this.onClose, required this.title});

  final VoidCallback onClose;
  final String title;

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
          Text(title, style: text.titleLarge),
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


/// One habit's year: its name and streak, a month axis, then the grid.
///
/// The reference's year card is a contribution graph per habit rather than one shared grid,
/// which is the only version that answers "which habit is slipping".
class YearHabitBlock extends StatelessWidget {
  const YearHabitBlock({
    super.key,
    required this.row,
    required this.windowStart,
    required this.windowEnd,
    required this.ink,
    required this.muted,
  });

  final ShareCardRow row;
  final Day windowStart;
  final Day windowEnd;
  final Color ink;
  final Color muted;

  @override
  Widget build(BuildContext context) {
    final HabitColorRamp ramp = context.habitRampFor(row.hue);
    final Color accent = ramp.accent;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Icon(AppHabitIcons.at(row.iconIndex), size: 13, color: accent),
            const SizedBox(width: 3),
            Expanded(
              child: Text(
                row.title,
                style: TextStyle(
                  color: accent,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Icon(Icons.check_rounded, size: 9, color: muted),
            const SizedBox(width: 2),
            Text(
              '${row.streak}',
              style: TextStyle(color: muted, fontSize: 9),
            ),
          ],
        ),
        const SizedBox(height: 3),
        YearGrid(
          intensities: row.intensities,
          windowStart: windowStart,
          windowEnd: windowEnd,
          ramp: ramp,
          muted: muted,
        ),
      ],
    );
  }
}

/// `Jan Feb … Dec` above the grid.
class MonthAxis extends StatelessWidget {
  const MonthAxis({super.key, required this.year, required this.muted});

  final int year;
  final Color muted;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        for (int index = 1; index <= 12; index++)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(left: 2),
              child: Text(
                AppDates.monthShort(Day(year, index, 1)),
                style: TextStyle(color: muted, fontSize: 5.5),
              ),
            ),
          ),
      ],
    );
  }
}

/// A trailing year, as weeks down the columns and weekdays across the rows.
///
/// The GitHub profile shape: the window ends **today**, so there is no cell for a day that has
/// not happened. Month labels sit above the column where each month begins — the way GitHub does
/// it — so a window that starts mid-December still labels itself honestly.
class YearGrid extends StatelessWidget {
  const YearGrid({
    super.key,
    required this.intensities,
    required this.windowStart,
    required this.windowEnd,
    required this.ramp,
    required this.muted,
  });

  /// One entry per day of the window, index 0 = [windowStart].
  final List<double> intensities;

  final Day windowStart;
  final Day windowEnd;
  final HabitColorRamp ramp;
  final Color muted;

  @override
  Widget build(BuildContext context) {
    final Day firstColumn = windowStart.startOfWeek(kDefaultWeekStartDay);
    final int columns =
        ((windowEnd.daysSince(firstColumn)) ~/ 7) + 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        // Month labels sit over the column where each month begins. They are positioned rather
        // than laid out in equal columns: a column is ~15px wide, and "Jan" does not fit, so an
        // equal-columns row clipped every label to its first letter.
        LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final double columnWidth = constraints.maxWidth / columns;
            return SizedBox(
              height: 8,
              child: Stack(
                clipBehavior: Clip.none,
                children: <Widget>[
                  for (int column = 0; column < columns; column++)
                    if (_monthLabelAt(firstColumn, column) != null)
                      Positioned(
                        left: column * columnWidth,
                        top: 0,
                        child: Text(
                          _monthLabelAt(firstColumn, column)!,
                          style: TextStyle(color: muted, fontSize: 5.5),
                        ),
                      ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 1),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            for (int column = 0; column < columns; column++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(right: 1.5),
                  child: Column(
                    children: <Widget>[
                      for (int rowIndex = 0; rowIndex < 7; rowIndex++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 1.5),
                          child: AspectRatio(
                            aspectRatio: 1,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: _colourAt(
                                  firstColumn.addDays(column * 7 + rowIndex),
                                ),
                                borderRadius: BorderRadius.circular(1),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  /// The month name if [column] contains the 1st of a month inside the window, else null.
  String? _monthLabelAt(Day firstColumn, int column) {
    for (int rowIndex = 0; rowIndex < 7; rowIndex++) {
      final Day day = firstColumn.addDays(column * 7 + rowIndex);
      if (day.day == 1 && !day.isBefore(windowStart) && !day.isAfter(windowEnd)) {
        return AppDates.monthShort(day);
      }
    }
    return null;
  }

  /// Three weights, so a whole year always has shape.
  ///
  /// * outside the window — not drawn at all;
  /// * before the habit existed — barely there, or the year reads as three months long;
  /// * not done — a definite tint;
  /// * done — the habit's colour.
  Color _colourAt(Day day) {
    if (day.isBefore(windowStart) || day.isAfter(windowEnd)) {
      return const Color(0x00000000);
    }
    final int index = day.daysSince(windowStart);
    if (index < 0 || index >= intensities.length) {
      return const Color(0x00000000);
    }
    final double intensity = intensities[index];
    if (intensity == ShareCardRow.notStarted) {
      return ramp.accent.withValues(alpha: 0.05);
    }
    if (intensity <= 0) {
      return ramp.accent.withValues(alpha: 0.18);
    }
    final int step = (intensity * ramp.length).ceil().clamp(1, ramp.length) - 1;
    return ramp.stepAt(step);
  }
}

