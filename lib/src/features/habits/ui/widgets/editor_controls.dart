import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../shared/design/design.dart';

/// A labelled block of the form.
class EditorSection extends StatelessWidget {
  const EditorSection({
    super.key,
    required this.label,
    required this.child,
    this.error,
    this.hint,
  });

  final String? label;
  final Widget child;
  final String? error;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (label != null) ...<Widget>[
          Text(
            label!,
            style: text.labelSmall?.copyWith(color: palette.onSurfaceMuted),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        child,
        if (hint != null) ...<Widget>[
          const SizedBox(height: AppSpacing.sm),
          Text(
            hint!,
            style: text.bodySmall?.copyWith(color: palette.onSurfaceMuted),
          ),
        ],
        if (error != null) ...<Widget>[
          const SizedBox(height: AppSpacing.sm),
          Text(
            error!,
            style: text.bodySmall?.copyWith(color: palette.danger),
          ),
        ],
      ],
    );
  }
}

/// A text field that belongs to this design system rather than to Material.
class EditorTextField extends StatelessWidget {
  const EditorTextField({
    super.key,
    required this.controller,
    this.label,
    this.hint,
    this.error,
    this.maxLines = 1,
    this.keyboardType,
    this.inputFormatters,
    this.onChanged,
    this.autofocus = false,
  });

  final TextEditingController controller;
  final String? label;
  final String? hint;
  final String? error;
  final int maxLines;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final OutlineInputBorder border = OutlineInputBorder(
      borderRadius: AppRadii.mdAll,
      borderSide: BorderSide(color: palette.border),
    );

    return TextField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      onChanged: onChanged,
      autofocus: autofocus,
      style: text.bodyLarge,
      cursorColor: palette.onSurface,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        errorText: error,
        filled: true,
        fillColor: palette.surfaceSunken,
        labelStyle: text.bodySmall?.copyWith(color: palette.onSurfaceMuted),
        hintStyle: text.bodyMedium?.copyWith(color: palette.onSurfaceMuted),
        errorStyle: text.bodySmall?.copyWith(color: palette.danger),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        border: border,
        enabledBorder: border,
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadii.mdAll,
          borderSide: BorderSide(
            color: palette.onSurface,
            width: AppSizes.borderStrong,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: AppRadii.mdAll,
          borderSide: BorderSide(color: palette.danger),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: AppRadii.mdAll,
          borderSide: BorderSide(color: palette.danger, width: AppSizes.borderStrong),
        ),
      ),
    );
  }
}

/// The twelve offered hues.
///
/// Swatches are drawn from the same generator the rest of the app uses, so the
/// colour you pick here is exactly the colour the grid will render.
class HueSwatches extends StatelessWidget {
  const HueSwatches({
    super.key,
    required this.selectedHue,
    required this.onSelected,
  });

  final double selectedHue;
  final ValueChanged<double> onSelected;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;

    return SizedBox(
      height: AppSizes.tapTarget,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: AppHabitHues.all.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
        itemBuilder: (BuildContext context, int index) {
          final double hue = AppHabitHues.all[index];
          final bool isSelected = hue == selectedHue;
          final Color colour = context.habitRampFor(hue).accent;

          return Semantics(
            button: true,
            selected: isSelected,
            label: 'Hue ${hue.round()}',
            excludeSemantics: true,
            child: GestureDetector(
              onTap: () => onSelected(hue),
              behavior: HitTestBehavior.opaque,
              child: Center(
                child: AnimatedContainer(
                  duration: AppMotion.effective(context, AppDurations.fast),
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: colour,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isSelected
                          ? palette.onSurface
                          : const Color(0x00000000),
                      width: AppSizes.borderStrong,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// A row of mutually exclusive options.
class ChoiceChips extends StatelessWidget {
  const ChoiceChips({
    super.key,
    required this.options,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<String> options;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Row(
      children: List<Widget>.generate(options.length, (int index) {
        final bool isSelected = index == selectedIndex;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(
              right: index == options.length - 1 ? 0 : AppSpacing.sm,
            ),
            child: Semantics(
              button: true,
              selected: isSelected,
              child: GestureDetector(
                onTap: () => onSelected(index),
                behavior: HitTestBehavior.opaque,
                child: AnimatedContainer(
                  duration: AppMotion.effective(context, AppDurations.fast),
                  curve: AppCurves.enter,
                  height: AppSizes.controlHeight,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? palette.onSurface
                        : palette.surfaceSunken,
                    borderRadius: AppRadii.mdAll,
                    border: Border.all(
                      color: isSelected
                          ? palette.onSurface
                          : palette.border,
                      width: AppSizes.hairline,
                    ),
                  ),
                  child: Text(
                    options[index],
                    style: text.labelLarge?.copyWith(
                      color: isSelected
                          ? palette.background
                          : palette.onSurfaceMuted,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}

/// A grid of toggleable day numbers or letters.
class DayGridPicker extends StatelessWidget {
  const DayGridPicker({
    super.key,
    required this.values,
    required this.labels,
    required this.selected,
    required this.onToggle,
    this.columns = 7,
  });

  final List<int> values;
  final List<String> labels;
  final Set<int> selected;
  final ValueChanged<int> onToggle;
  final int columns;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: List<Widget>.generate(values.length, (int index) {
        final int value = values[index];
        final bool isSelected = selected.contains(value);
        return Semantics(
          button: true,
          selected: isSelected,
          label: labels[index],
          excludeSemantics: true,
          child: GestureDetector(
            onTap: () => onToggle(value),
            behavior: HitTestBehavior.opaque,
            child: AnimatedContainer(
              duration: AppMotion.effective(context, AppDurations.fast),
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isSelected ? palette.onSurface : palette.surfaceSunken,
                borderRadius: AppRadii.smAll,
                border: Border.all(
                  color: isSelected ? palette.onSurface : palette.border,
                  width: AppSizes.hairline,
                ),
              ),
              child: Text(
                labels[index],
                style: text.bodySmall?.copyWith(
                  color: isSelected
                      ? palette.background
                      : palette.onSurfaceMuted,
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}

/// An integer with explicit plus and minus, for small bounded counts.
class NumberStepper extends StatelessWidget {
  const NumberStepper({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 1,
    this.max = 99,
    this.suffix,
  });

  final int value;
  final ValueChanged<int> onChanged;
  final int min;
  final int max;
  final String? suffix;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;

    Widget button(IconData icon, int next, bool enabled) => Semantics(
      button: true,
      enabled: enabled,
      child: GestureDetector(
        onTap: enabled ? () => onChanged(next) : null,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          width: AppSizes.tapTarget,
          height: AppSizes.controlHeight,
          child: Icon(
            icon,
            size: AppSizes.iconMd,
            color: enabled ? palette.onSurface : palette.onSurfaceDisabled,
          ),
        ),
      ),
    );

    return Row(
      children: <Widget>[
        button(
          AppIcons.minus,
          value - 1,
          value > min,
        ),
        SizedBox(
          width: 44,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: text.bodyLarge,
          ),
        ),
        button(AppIcons.add, value + 1, value < max),
        if (suffix != null) ...<Widget>[
          const SizedBox(width: AppSpacing.sm),
          Text(
            suffix!,
            style: text.bodySmall?.copyWith(color: palette.onSurfaceMuted),
          ),
        ],
      ],
    );
  }
}

/// A grid of equally sized choices.
///
/// Equal width is the point. A `Wrap` of pills sizes each chip to its label, so
/// "A few times" ends up twice the width of "Every day" and the row reads as
/// ragged. A grid gives every option the same box, which is what makes a set of
/// alternatives look like a set.
class ChoiceGrid extends StatelessWidget {
  const ChoiceGrid({
    super.key,
    required this.options,
    required this.selectedIndex,
    required this.onSelected,
    this.columns = 2,
    this.itemHeight = 56,
  });

  final List<String> options;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final int columns;
  final double itemHeight;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;

    final List<Widget> rows = <Widget>[];
    for (int start = 0; start < options.length; start += columns) {
      final List<Widget> cells = <Widget>[];
      for (int column = 0; column < columns; column++) {
        final int index = start + column;
        cells.add(
          Expanded(
            child: index < options.length
                ? _cell(context, index, palette, text)
                : const SizedBox.shrink(),
          ),
        );
        if (column != columns - 1) {
          cells.add(const SizedBox(width: AppSpacing.sm));
        }
      }
      // No `stretch` here: this Row lives inside a scrollable, so its height is
      // unbounded and `stretch` would forward `h=Infinity` to cells that declare
      // a fixed height — an impossible pair of constraints. Equal heights come
      // from every cell declaring the same [itemHeight], which is guaranteed
      // anyway.
      rows.add(Row(children: cells));
      if (start + columns < options.length) {
        rows.add(const SizedBox(height: AppSpacing.sm));
      }
    }
    return Column(mainAxisSize: MainAxisSize.min, children: rows);
  }

  Widget _cell(
    BuildContext context,
    int index,
    AppPalette palette,
    TextTheme text,
  ) {
    final bool isSelected = index == selectedIndex;
    return Semantics(
      button: true,
      selected: isSelected,
      child: GestureDetector(
        onTap: () => onSelected(index),
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: AppMotion.effective(context, AppDurations.fast),
          curve: AppCurves.enter,
          height: itemHeight,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          decoration: BoxDecoration(
            color: isSelected ? palette.onSurface : palette.surfaceSunken,
            borderRadius: AppRadii.mdAll,
            border: Border.all(
              color: isSelected ? palette.onSurface : palette.border,
              width: AppSizes.hairline,
            ),
          ),
          child: Text(
            options[index],
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: text.labelLarge?.copyWith(
              color: isSelected ? palette.background : palette.onSurfaceMuted,
            ),
          ),
        ),
      ),
    );
  }
}

/// The icon picker.
///
/// A wrapped grid rather than a scrolling row: with two dozen glyphs, seeing them all at
/// once is the difference between choosing an icon and hunting for one.
class IconPicker extends StatelessWidget {
  const IconPicker({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;

    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: <Widget>[
        for (int index = 0; index < AppHabitIcons.count; index++)
          Semantics(
            button: true,
            selected: index == selectedIndex,
            label: 'Icon ${index + 1}',
            excludeSemantics: true,
            child: GestureDetector(
              onTap: () => onSelected(index),
              behavior: HitTestBehavior.opaque,
              child: AnimatedContainer(
                duration: AppMotion.effective(context, AppDurations.fast),
                curve: AppCurves.enter,
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: index == selectedIndex
                      ? palette.onSurface
                      : palette.surfaceSunken,
                  borderRadius: AppRadii.smAll,
                  border: Border.all(
                    color: index == selectedIndex
                        ? palette.onSurface
                        : palette.border,
                    width: AppSizes.hairline,
                  ),
                ),
                child: Icon(
                  AppHabitIcons.at(index),
                  size: AppSizes.iconMd,
                  color: index == selectedIndex
                      ? palette.background
                      : palette.onSurfaceMuted,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
