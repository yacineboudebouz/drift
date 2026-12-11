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
import '../../../../shared/widgets/app_circle_action.dart';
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
          in ref.watch(dayAgendaProvider)?.entries ?? const <HabitDayEntry>[])
        entry.habit.id: entry.history,
    };
    _selectedIds ??= habits.map((Habit habit) => habit.id).toSet();
    final List<Habit> chosen = habits
        .where((Habit habit) => _selectedIds!.contains(habit.id))
        .toList(growable: false);

    // The year window ends at its anchor: today for the current year, the
    // last day of the year being viewed for earlier ones. The rules
    // default the anchor to `month`, which this screen always holds at the
    // 1st — ending the window there put every recently checked day after
    // it, leaving an empty year grid and a disabled share button.
    final Day yearAnchor = _month!.year == today.year
        ? today
        : Day(_month!.year, 12, 31);
    final ShareCardData card = ShareCardRules.build(
      habits: chosen,
      logsByHabit: logs,
      month: _month!,
      period: _period,
      today: _period == ShareCardPeriod.year ? yearAnchor : _month!,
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
                    horizontal: AppSpacing.lg,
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
              canGoForward: _period == ShareCardPeriod.year
                  ? _month!.year < today.year
                  : !_stepPeriod(1).isAfter(Day(today.year, today.month, 1)),
              isSharing: _isSharing,
              canShare: card.hasActivity,
              error: _error,
              onPreviousMonth: () => setState(() => _month = _stepPeriod(-1)),
              onNextMonth: () => setState(() => _month = _stepPeriod(1)),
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

  /// The navigator step: one month in month mode, one year in year mode.
  ///
  /// The label only ever shows one unit, so a step must move that unit —
  /// stepping months in year mode made the whole trailing window slide a
  /// month at a time instead of switching year.
  Day _stepPeriod(int delta) {
    final Day base = _month!;
    return _period == ShareCardPeriod.year
        ? Day(base.year + delta, base.month, 1)
        : Day(base.year, base.month + delta, 1);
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

/// The plate colours, in the reference's order: pastels, because the plate
/// is a frame around the card — a saturated frame would shout over the
/// habits' own colours inside it. The first is the default.
abstract final class SharePlate {
  static const List<Color> colours = <Color>[
    Color(0xFFBFDDF5),
    Color(0xFFB9E7C9),
    Color(0xFFF9E19A),
    Color(0xFFF5C8A5),
    Color(0xFFDDC7EE),
    Color(0xFFF5C3D3),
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
    final Color plateColour = plate ?? const Color(0xFFBFDDF5);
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
      decoration: BoxDecoration(
        color: plateColour,
        borderRadius: BorderRadius.circular(24),
      ),
      padding: const EdgeInsets.all(10),
      child: Container(
        decoration: BoxDecoration(
          color: cardColour,
          borderRadius: BorderRadius.circular(16),
        ),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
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
                      fontSize: 24,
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
              for (final ShareCardRow row in card.rows)
                Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: ShareCardHabitRow(
                    row: row,
                    ink: ink,
                    muted: muted,
                    emptyColour: isLightCard
                        ? const Color(0xFFEDE4D3)
                        : const Color(0xFF2E2A24),
                  ),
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFFBE9A7),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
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
      ),
    );
  }
}

/// One habit on the month card: its name and day count, then a square per
/// day across the full width.
///
/// The name row carries the month's done count at its right edge, so the
/// squares underneath stay a simple rhythm of done / not-done with no
/// weekday or day-number header to decode.
class ShareCardHabitRow extends StatelessWidget {
  const ShareCardHabitRow({
    super.key,
    required this.row,
    required this.ink,
    required this.muted,
    required this.emptyColour,
  });

  final ShareCardRow row;
  final Color ink;
  final Color muted;

  /// A day that was not done — missed, not yet started, or still to come.
  final Color emptyColour;

  @override
  Widget build(BuildContext context) {
    final HabitColorRamp ramp = context.habitRampFor(row.hue);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            // The reference puts this dot before the habit name, and the row's cells
            // carry the same colour, so it is a key rather than decoration.
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: ramp.accent,
                // The reference's own key: the row's cells carry this colour.
                // unslop-anything-ignore status-dot
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                row.title,
                style: TextStyle(
                  color: ink,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text(
              '${row.doneDays} ${AppStrings.days(row.doneDays)}',
              style: TextStyle(color: muted, fontSize: 11),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: <Widget>[
            for (int index = 0; index < row.intensities.length; index++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 1.2),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: _colourFor(index, ramp),
                        borderRadius: BorderRadius.circular(2.5),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Color _colourFor(int index, HabitColorRamp ramp) {
    final double intensity = row.intensities[index];
    if (intensity <= 0) {
      // One quiet beige for every kind of not-done, so the row reads as a
      // rhythm of done days over blank paper.
      return emptyColour;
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
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                flex: 5,
                child: ControlButton(
                  icon: period == ShareCardPeriod.month
                      ? Icons.calendar_view_month_rounded
                      : Icons.calendar_today_rounded,
                  iconColor: palette.accent,
                  label: period == ShareCardPeriod.month
                      ? AppStrings.sharePeriodMonth
                      : AppStrings.sharePeriodYear,
                  onPressed: () => onPeriod(
                    period == ShareCardPeriod.month
                        ? ShareCardPeriod.year
                        : ShareCardPeriod.month,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                flex: 6,
                child: MonthNavigator(
                  label: monthLabel,
                  onPrevious: onPreviousMonth,
                  onNext: canGoForward ? onNextMonth : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: <Widget>[
              Expanded(
                flex: 5,
                child: ControlButton(
                  icon: Icons.format_list_bulleted_rounded,
                  label: AppStrings.shareHabits(habitCount),
                  onPressed: onHabits,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                flex: 4,
                child: ShapeButton(
                  label: shape.label,
                  onPressed: () => onShape(
                    CardShape.values[(shape.index + 1) %
                        CardShape.values.length],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          PlateBar(
            isLightCard: isLightCard,
            plateIndex: plateIndex,
            onToggleLight: onToggleLight,
            onPlate: onPlate,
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
            label: AppStrings.shareCardAction,
            icon: AppIcons.share,
            tone: AppButtonTone.accent,
            isBusy: isSharing,
            onPressed: canShare ? onShare : null,
          ),
        ],
      ),
    );
  }
}

/// A white pill control with an icon and a label.
class ControlButton extends StatelessWidget {
  const ControlButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.iconColor,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  /// Null means [AppPalette.onSurface]; the period button passes the brand
  /// accent, matching the reference's blue calendar glyph.
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: label,
      child: GestureDetector(
        onTap: onPressed,
        behavior: HitTestBehavior.opaque,
        child: Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: AppRadii.pillAll,
            border: Border.all(color: palette.border, width: AppSizes.hairline),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Icon(
                icon,
                size: AppSizes.iconMd,
                color: iconColor ?? palette.onSurface,
              ),
              const SizedBox(width: AppSpacing.sm),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodyLarge?.copyWith(
                    color: palette.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// ‹ Dec 2026 › — chevrons at the edges, the label centred between them.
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
      height: 48,
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: AppRadii.pillAll,
        border: Border.all(color: palette.border, width: AppSizes.hairline),
      ),
      child: Row(
        children: <Widget>[
          MonthStepperButton(
            icon: AppIcons.back,
            label: AppStrings.previousMonth,
            isEnabled: true,
            onTap: onPrevious,
          ),
          Expanded(
            child: Center(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.bodyLarge?.copyWith(
                  color: palette.onSurface,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          MonthStepperButton(
            icon: AppIcons.chevron,
            label: AppStrings.nextMonth,
            isEnabled: onNext != null,
            onTap: onNext ?? () {},
          ),
        ],
      ),
    );
  }
}

/// One chevron at a navigator's edge, disabled in place at the bound.
class MonthStepperButton extends StatelessWidget {
  const MonthStepperButton({
    super.key,
    required this.icon,
    required this.label,
    required this.isEnabled,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool isEnabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;

    return Semantics(
      button: true,
      enabled: isEnabled,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: isEnabled ? onTap : null,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          width: 44,
          height: 48,
          child: Center(
            child: Icon(
              icon,
              size: AppSizes.iconMd,
              color: isEnabled ? palette.onSurface : palette.onSurfaceDisabled,
            ),
          ),
        ),
      ),
    );
  }
}

/// The card shape: one accent pill naming the current shape.
///
/// Tapping cycles Fit → 9:16 → 1:1 — the same no-menu gesture as the
/// period button, so the control row stays two pills instead of four.
class ShapeButton extends StatelessWidget {
  const ShapeButton({super.key, required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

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
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: palette.accent,
            borderRadius: AppRadii.pillAll,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(AppIcons.check, size: 16, color: palette.onAccent),
              const SizedBox(width: AppSpacing.xs),
              Text(
                label,
                style: text.bodyLarge?.copyWith(
                  color: palette.onAccent,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The tone toggle and the plate colours, in one white pill.
class PlateBar extends StatelessWidget {
  const PlateBar({
    super.key,
    required this.isLightCard,
    required this.plateIndex,
    required this.onToggleLight,
    required this.onPlate,
  });

  final bool isLightCard;
  final int plateIndex;
  final VoidCallback onToggleLight;
  final ValueChanged<int> onPlate;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;

    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: AppRadii.pillAll,
        border: Border.all(color: palette.border, width: AppSizes.hairline),
      ),
      child: Row(
        children: <Widget>[
          Semantics(
            button: true,
            label: AppStrings.shareCardTone,
            excludeSemantics: true,
            child: GestureDetector(
              onTap: onToggleLight,
              behavior: HitTestBehavior.opaque,
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: palette.warning.withValues(alpha: 0.35),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isLightCard
                      ? Icons.light_mode_rounded
                      : Icons.dark_mode_rounded,
                  size: 20,
                  color: palette.onSurface,
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Row(
              children: <Widget>[
                for (
                  int index = 0;
                  index < SharePlate.colours.length;
                  index++
                ) ...<Widget>[
                  PlateSwatch(
                    colour: SharePlate.colours[index],
                    isSelected: plateIndex == index,
                    onPressed: () => onPlate(index),
                  ),
                  if (index != SharePlate.colours.length - 1) const Spacer(),
                ],
              ],
            ),
          ),
        ],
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
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: colour,
            shape: BoxShape.circle,
            border: Border.all(
              color: isSelected ? palette.onSurface : const Color(0x00000000),
              width: 2.5,
            ),
          ),
        ),
      ),
    );
  }
}

class ShareCardHeader extends StatelessWidget {
  const ShareCardHeader({
    super.key,
    required this.onClose,
    required this.title,
  });

  final VoidCallback onClose;
  final String title;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        0,
      ),
      child: Row(
        children: <Widget>[
          AppCircleAction(
            icon: AppIcons.back,
            label: AppStrings.back,
            onPressed: onClose,
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            title,
            style: text.titleLarge?.copyWith(
              color: palette.onSurface,
              fontWeight: FontWeight.w800,
            ),
          ),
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
            Text('${row.streak}', style: TextStyle(color: muted, fontSize: 9)),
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
    final int columns = ((windowEnd.daysSince(firstColumn)) ~/ 7) + 1;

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
      if (day.day == 1 &&
          !day.isBefore(windowStart) &&
          !day.isAfter(windowEnd)) {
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
