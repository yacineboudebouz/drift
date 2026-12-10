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

    final ShareCardData card = ShareCardRules.build(
      habits: habits,
      logsByHabit: logs,
      month: today,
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
                            child: MonthCard(card: card, shape: _shape),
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
  const MonthCard({super.key, required this.card, required this.shape});

  final ShareCardData card;
  final CardShape shape;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final Day month = Day(card.year, card.month, 1);
    final List<int> header = ShareCardRules.weekdayHeader(month);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.background,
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
                Text(AppDates.monthLong(month), style: text.titleLarge),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  '${card.year}',
                  style: text.bodySmall?.copyWith(
                    color: palette.onSurfaceMuted,
                  ),
                ),
                const Spacer(),
                Text(
                  AppStrings.appName,
                  style: text.labelSmall?.copyWith(
                    color: palette.onSurfaceMuted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: <Widget>[
                for (final int weekday in header)
                  Expanded(
                    child: Center(
                      child: Text(
                        AppDates.weekdayLetter(weekday),
                        style: text.labelSmall?.copyWith(
                          color: palette.onSurfaceMuted,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            for (final ShareCardRow row in card.rows)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: ShareCardHabitRow(row: row),
              ),
            const Spacer(),
            Text(
              AppDates.dayHeader(month, month),
              style: text.bodySmall?.copyWith(color: palette.onSurfaceMuted),
            ),
          ],
        ),
      ),
    );
  }
}

/// One habit: its name, and its month.
class ShareCardHabitRow extends StatelessWidget {
  const ShareCardHabitRow({super.key, required this.row});

  final ShareCardRow row;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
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
            height: 10,
            child: Row(
              children: <Widget>[
                for (final double intensity in row.intensities)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(right: 2),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: intensity <= 0
                              ? palette.surfaceSunken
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
