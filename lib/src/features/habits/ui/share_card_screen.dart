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
import '../../../shared/widgets/app_pill.dart';
import '../../../shared/widgets/app_dialog.dart';
import '../../../shared/widgets/app_text_action.dart';
import '../domain/domain.dart';
import 'day_agenda_provider.dart';

/// A month as an image.
///
/// Rendered from a live widget tree and captured with a `RepaintBoundary`, which is
/// the only way to get the app's own type and colour ramps into a PNG without
/// reimplementing them in a canvas. The preview *is* the output — what you see is
/// exactly what is captured, at 3× for a crisp share.
class ShareCardScreen extends ConsumerStatefulWidget {
  const ShareCardScreen({super.key});

  @override
  ConsumerState<ShareCardScreen> createState() => _ShareCardScreenState();
}

class _ShareCardScreenState extends ConsumerState<ShareCardScreen> {
  final GlobalKey _boundary = GlobalKey();
  CardShape _shape = CardShape.square;

  /// Null means "the app's own background". An explicit tone is a share choice, not a
  /// theme: the card leaves the app, so it should be allowed to look like a poster.
  Color? _background;

  ShareCardPeriod _period = ShareCardPeriod.month;

  /// Which habits are on the card. Empty until the list loads, then all of them.
  Set<String>? _selectedIds;
  bool _isSharing = false;
  String? _error;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final Day today = ref.watch(todayProvider);
    final List<Habit> habits =
        ref.watch(activeHabitsProvider).value ?? const <Habit>[];

    // Reuses the agenda's logs rather than querying again: the card and the list must
    // never be able to disagree about what happened this month.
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
      month: today,
      period: _period,
    );

    return Scaffold(
      backgroundColor: palette.background,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            ShareCardHeader(onClose: () => Navigator.of(context).pop()),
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
                  : Center(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: AspectRatio(
                          aspectRatio: _shape.ratio,
                          child: RepaintBoundary(
                            key: _boundary,
                            child: MonthCard(
                              card: card,
                              shape: _shape,
                              background: _background,
                              period: _period,
                            ),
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
                        onTap: () =>
                            setState(() => _period = ShareCardPeriod.month),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      AppPill(
                        label: AppStrings.sharePeriodYear,
                        isSelected: _period == ShareCardPeriod.year,
                        onTap: () =>
                            setState(() => _period = ShareCardPeriod.year),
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
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      for (final CardShape shape in CardShape.values) ...<Widget>[
                        AppPill(
                          label: shape.label,
                          isSelected: _shape == shape,
                          onTap: () => setState(() => _shape = shape),
                        ),
                        if (shape != CardShape.values.last)
                          const SizedBox(width: AppSpacing.sm),
                      ],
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

  /// Choose which habits appear. A card with thirty rows is a spreadsheet, so the cap
  /// stays at the domain's maximum even when every habit is picked.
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

/// What the card is shaped like.
enum CardShape {
  square('1:1', 1),
  portrait('9:16', 9 / 16),
  landscape('16:9', 16 / 9);

  const CardShape(this.label, this.ratio);

  final String label;

  /// Width / height, which is the order `AspectRatio` wants.
  final double ratio;
}

/// The image itself.
class MonthCard extends StatelessWidget {
  const MonthCard({
    super.key,
    required this.card,
    required this.shape,
    this.background,
    this.period = ShareCardPeriod.month,
  });

  final ShareCardData card;
  final CardShape shape;
  final ShareCardPeriod period;

  /// Null uses the app background.
  final Color? background;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme theme = Theme.of(context).textTheme;

    // Text and rule colours follow the card, not the app: a bone card with dark-app
    // text would be unreadable, and the card has to stand on its own once shared.
    final Color fill = background ?? palette.background;
    final bool isLight =
        ThemeData.estimateBrightnessForColor(fill) == Brightness.light;
    final Color ink = isLight ? const Color(0xFF0D0F11) : const Color(0xFFECEEF1);
    final Color muted = isLight
        ? const Color(0xFF5C636B)
        : const Color(0xFF9BA3AD);
    final TextTheme text = theme.apply(bodyColor: ink, displayColor: ink);
    final Day month = Day(card.year, card.month, 1);
    final bool isYear = period == ShareCardPeriod.year;
    final List<String> header = isYear
        ? <String>[
            for (int index = 1; index <= 12; index++)
              AppDates.monthShort(Day(card.year, index, 1)).substring(0, 1),
          ]
        : <String>[
            for (final int weekday in ShareCardRules.weekdayHeader(month))
              AppDates.weekdayLetter(weekday),
          ];

    return DecoratedBox(
      decoration: BoxDecoration(
        color: fill,
        borderRadius: AppRadii.xlAll,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                Text(
                  isYear ? '${card.year}' : AppDates.monthLong(month),
                  style: text.titleLarge,
                ),
                const SizedBox(width: AppSpacing.sm),
                if (!isYear)
                  Text(
                    '${card.year}',
                    style: text.bodySmall?.copyWith(color: muted),
                  ),
                const Spacer(),
                Text(
                  AppStrings.appName,
                  style: text.labelSmall?.copyWith(color: muted),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: <Widget>[
                // The habit-name column is 84 wide plus its gap, in every mode. Without
                // this offset the weekday letters sat over the names.
                const SizedBox(width: 84 + AppSpacing.sm),
                for (final String label in header)
                  Expanded(
                    child: Center(
                      child: Text(
                        label,
                        style: text.labelSmall?.copyWith(color: muted),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            for (final ShareCardRow row in card.rows)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: ShareCardHabitRow(
                  row: row,
                  emptyCellColour: ink.withValues(alpha: 0.14),
                ),
              ),
            const Spacer(),
            Text(
              isYear
                  ? AppStrings.shareYearCaption
                  : AppStrings.shareCardFooter(card.rows.length),
              style: text.bodySmall?.copyWith(color: muted),
            ),
          ],
        ),
      ),
    );
  }
}

/// One habit: its name, and its month.
class ShareCardHabitRow extends StatelessWidget {
  const ShareCardHabitRow({
    super.key,
    required this.row,
    required this.emptyCellColour,
  });

  final ShareCardRow row;

  /// The card's own faint ink. An empty day has to be visible on a graphite card *and* a
  /// bone one, and the app's sunken colour is only right for one of those.
  final Color emptyCellColour;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final HabitColorRamp ramp = context.habitRampFor(row.hue);

    return Row(
      children: <Widget>[
        SizedBox(
          width: 84,
          child: Text(
            row.title,
            style: text.bodySmall,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: SizedBox(
            height: 16,
            child: Row(
              // `stretch` gives each cell the row's height. Without it a DecoratedBox
              // with no child collapses to zero — which is why the grid was invisible.
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                for (final double intensity in row.intensities)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(right: 2),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: intensity <= 0
                              ? emptyCellColour
                              : ramp.stepAt(
                                  (intensity * ramp.length).ceil().clamp(
                                    1,
                                    ramp.length,
                                  ) -
                                      1,
                                ),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class ShareCardHeader extends StatelessWidget {
  const ShareCardHeader({super.key, required this.onClose});

  final VoidCallback onClose;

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
          Text(AppStrings.shareCard, style: text.titleLarge),
        ],
      ),
    );
  }
}

/// Background choices for the card.
///
/// The first is the app's own background; the rest are deliberately neutral. A card is a
/// picture of *your* habits, so the background should never compete with the colour the
/// habits themselves are carrying.
class CardColourRow extends StatelessWidget {
  const CardColourRow({super.key, required this.selected, required this.onSelected});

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
          // A builder, not a mapped column: a dialog with thirty habits should not build
          // thirty rows to show eight of them.
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 320),
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: widget.habits.length,
              itemBuilder: (BuildContext context, int index) {
                final Habit habit = widget.habits[index];
                final bool isChosen = _chosen.contains(habit.id);
                // GestureDetector, not InkWell: a dialog panel is a DecoratedBox, so
                // there is no Material ancestor for ink to print on — and the rest of
                // the app uses GestureDetector anyway.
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
