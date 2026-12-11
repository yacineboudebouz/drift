import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/content/app_strings.dart';
import '../../../../shared/design/design.dart';
import '../../../../shared/widgets/app_confirm_dialog.dart';
import '../../../../shared/widgets/app_surface.dart';
import '../../../../shared/widgets/app_text_action.dart';
import '../../data/providers/category_providers.dart';
import '../../domain/domain.dart';

/// Manage the categories habits can be filed under.
///
/// Deliberately a list with one field, not a form: a category is a name and a colour,
/// and asking for anything else would be inventing structure the user did not ask for.
class CategoriesScreen extends ConsumerStatefulWidget {
  const CategoriesScreen({super.key});

  @override
  ConsumerState<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends ConsumerState<CategoriesScreen> {
  final TextEditingController _field = TextEditingController();
  double _hue = AppHabitHues.all.first;
  String? _error;

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final String? id = await ref
        .read(categoryRepositoryProvider)
        .create(name: _field.text, hue: _hue);
    if (!mounted) {
      return;
    }
    if (id == null) {
      // Blank or duplicate: say which, rather than clearing the field silently.
      setState(() => _error = AppStrings.categoryDuplicate);
      return;
    }
    _field.clear();
    setState(() => _error = null);
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final AsyncValue<List<Category>> categories = ref.watch(categoriesProvider);

    return Scaffold(
      backgroundColor: palette.background,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            CategoriesHeader(onClose: () => Navigator.of(context).pop()),
            Expanded(
              child: CustomScrollView(
                slivers: <Widget>[
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.sm,
                      AppSpacing.lg,
                      0,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: TextField(
                                  controller: _field,
                                  textCapitalization: TextCapitalization.words,
                                  style: text.bodyMedium,
                                  cursorColor: palette.onSurface,
                                  onSubmitted: (_) => _add(),
                                  decoration: InputDecoration(
                                    hintText: AppStrings.categoryNameHint,
                                    hintStyle: text.bodyMedium?.copyWith(
                                      color: palette.onSurfaceMuted,
                                    ),
                                    filled: true,
                                    fillColor: palette.surfaceSunken,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: AppSpacing.md,
                                      vertical: AppSpacing.md,
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: AppRadii.mdAll,
                                      borderSide: BorderSide(
                                        color: palette.border,
                                      ),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: AppRadii.mdAll,
                                      borderSide: BorderSide(
                                        color: palette.border,
                                      ),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: AppRadii.mdAll,
                                      borderSide: BorderSide(
                                        color: palette.onSurface,
                                        width: AppSizes.borderStrong,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              AppTextAction(
                                label: AppStrings.noteAdd,
                                onPressed: _add,
                              ),
                            ],
                          ),
                          if (_error != null) ...<Widget>[
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              _error!,
                              style: text.bodySmall?.copyWith(
                                color: palette.danger,
                              ),
                            ),
                          ],
                          const SizedBox(height: AppSpacing.md),
                          HueRow(
                            selected: _hue,
                            onSelected: (double hue) {
                              setState(() => _hue = hue);
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  switch (categories) {
                    AsyncData<List<Category>>(
                      value: final List<Category> list,
                    ) =>
                      list.isEmpty
                          ? const SliverPadding(
                              padding: EdgeInsets.symmetric(
                                horizontal: AppSpacing.lg,
                              ),
                              sliver: SliverToBoxAdapter(
                                child: CategoryEmpty(),
                              ),
                            )
                          : SliverPadding(
                              padding: const EdgeInsets.fromLTRB(
                                AppSpacing.lg,
                                AppSpacing.lg,
                                AppSpacing.lg,
                                AppSpacing.huge,
                              ),
                              sliver: SliverList.separated(
                                itemCount: list.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: AppSpacing.sm),
                                itemBuilder:
                                    (BuildContext context, int index) =>
                                        CategoryTile(
                                          category: list[index],
                                          onDelete: () =>
                                              _confirmDelete(list[index]),
                                        ),
                              ),
                            ),
                    AsyncError<List<Category>>() => const SliverPadding(
                      padding: EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                      sliver: SliverToBoxAdapter(child: CategoryEmpty()),
                    ),
                    _ => const SliverToBoxAdapter(
                      child: SizedBox(height: AppSizes.tapTarget),
                    ),
                  },
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(Category category) async {
    final bool confirmed = await showAppConfirmDialog(
      context: context,
      title: AppStrings.categoryDeleteTitle,
      body: AppStrings.categoryDeleteBody,
      confirmLabel: AppStrings.detailDelete,
      isDestructive: true,
    );
    if (!confirmed || !mounted) {
      return;
    }
    await ref.read(categoryRepositoryProvider).delete(category.id);
  }
}

class CategoriesHeader extends StatelessWidget {
  const CategoriesHeader({super.key, required this.onClose});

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
          Text(AppStrings.categories, style: text.titleLarge),
        ],
      ),
    );
  }
}

/// The colour choices, as a scrolling row of swatches.
class HueRow extends StatelessWidget {
  const HueRow({super.key, required this.selected, required this.onSelected});

  final double selected;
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
          final bool isSelected = hue == selected;
          return GestureDetector(
            onTap: () => onSelected(hue),
            behavior: HitTestBehavior.opaque,
            child: Center(
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: context.habitRampFor(hue).accent,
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
          );
        },
      ),
    );
  }
}

class CategoryTile extends StatelessWidget {
  const CategoryTile({
    super.key,
    required this.category,
    required this.onDelete,
  });

  final Category category;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    // A spine, not a dot. A coloured dot beside a label is decoration; a spine files
    // the row the same way habit rows are filed, so colour means the same thing
    // everywhere.
    return ClipRRect(
      borderRadius: AppRadii.lgAll,
      child: Stack(
        children: <Widget>[
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: 3,
            child: ColoredBox(color: context.habitRampFor(category.hue).accent),
          ),
          AppSurface(
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    category.name,
                    style: text.bodyLarge,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                AppTextAction(
                  label: AppStrings.detailDelete,
                  tone: AppTextActionTone.danger,
                  onPressed: onDelete,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A pill per category, for the habit editor.
class CategoryPicker extends ConsumerWidget {
  const CategoryPicker({
    super.key,
    required this.selectedId,
    required this.onSelected,
  });

  final String? selectedId;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final List<Category> categories =
        ref.watch(categoriesProvider).value ?? const <Category>[];

    // Pastel when chosen — the category colour's palest step — paper when
    // not. Tapping the chosen chip again clears the selection, so there is
    // no separate "None" chip. Add is always here, even before the first
    // category exists.
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: <Widget>[
        for (final Category category in categories)
          Semantics(
            button: true,
            selected: selectedId == category.id,
            label: category.name,
            excludeSemantics: true,
            child: GestureDetector(
              onTap: () =>
                  onSelected(selectedId == category.id ? null : category.id),
              behavior: HitTestBehavior.opaque,
              child: Container(
                height: 40,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selectedId == category.id
                      ? context.habitRampFor(category.hue).weakest
                      : palette.surface,
                  borderRadius: AppRadii.pillAll,
                  border: Border.all(
                    color: palette.border,
                    width: AppSizes.hairline,
                  ),
                ),
                child: Text(
                  category.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.labelLarge?.copyWith(
                    color: palette.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        Semantics(
          button: true,
          label: AppStrings.addCategory,
          excludeSemantics: true,
          child: GestureDetector(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const CategoriesScreen()),
            ),
            behavior: HitTestBehavior.opaque,
            child: Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: palette.surface,
                borderRadius: AppRadii.pillAll,
                border: Border.all(
                  color: palette.border,
                  width: AppSizes.hairline,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(AppIcons.add, size: 16, color: palette.accent),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    AppStrings.addCategory,
                    style: text.labelLarge?.copyWith(
                      color: palette.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class CategoryEmpty extends StatelessWidget {
  const CategoryEmpty({super.key});

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(AppStrings.categoryEmpty, style: text.bodyLarge),
        const SizedBox(height: AppSpacing.xs),
        Text(
          AppStrings.categoryEmptyBody,
          style: text.bodySmall?.copyWith(color: palette.onSurfaceMuted),
        ),
      ],
    );
  }
}
