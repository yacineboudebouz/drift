import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/content/app_strings.dart';
import '../../../../shared/design/design.dart';
import '../../../../shared/models/day.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_icon_action.dart';
import '../../../../shared/widgets/app_text_action.dart';
import '../../domain/domain.dart';
import '../state/note_controller.dart';
import './voice_recorder_screen.dart';

/// Writing a note, on its own screen.
///
/// A form field wedged under a habit's action row gives a paragraph of thought about four
/// lines of room and half the screen's attention. Composing is its own act, so it gets its
/// own screen — and the photo and voice buttons live here, where they belong, rather than
/// crowding the list underneath.
class NoteComposerScreen extends ConsumerStatefulWidget {
  const NoteComposerScreen({
    super.key,
    required this.habitId,
    required this.habitTitle,
    required this.day,
    required this.hue,
  });

  final String habitId;
  final String habitTitle;
  final Day day;
  final double hue;

  @override
  ConsumerState<NoteComposerScreen> createState() => _NoteComposerScreenState();
}

class _NoteComposerScreenState extends ConsumerState<NoteComposerScreen> {
  final TextEditingController _field = TextEditingController();
  final FocusNode _focus = FocusNode();
  bool _isBusy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _focus.requestFocus());
  }

  @override
  void dispose() {
    _field.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final String body = _field.text.trim();
    if (body.isEmpty || _isBusy) {
      return;
    }
    setState(() => _isBusy = true);
    final bool saved = await ref
        .read(noteControllerProvider.notifier)
        .addText(habitId: widget.habitId, day: widget.day, body: body);
    if (!mounted) {
      return;
    }
    if (saved) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() => _isBusy = false);
  }

  Future<void> _addPhoto() async {
    if (_isBusy) {
      return;
    }
    setState(() => _isBusy = true);
    final bool added = await ref
        .read(noteControllerProvider.notifier)
        .addPhoto(habitId: widget.habitId, day: widget.day);
    if (!mounted) {
      return;
    }
    setState(() => _isBusy = false);
    if (added) {
      Navigator.of(context).pop(true);
    }
  }

  Future<void> _recordVoice() async {
    final bool? added = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => VoiceRecorderScreen(
          habitId: widget.habitId,
          day: widget.day,
          hue: widget.hue,
        ),
      ),
    );
    if ((added ?? false) && mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: palette.background,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.sm,
                0,
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          widget.habitTitle,
                          style: text.labelSmall?.copyWith(
                            color: palette.onSurfaceMuted,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          AppStrings.newNote,
                          style: text.titleLarge,
                        ),
                      ],
                    ),
                  ),
                  AppIconAction(
                    icon: AppIcons.notePhoto,
                    label: AppStrings.noteAddPhoto,
                    onPressed: _isBusy ? null : _addPhoto,
                  ),
                  AppIconAction(
                    icon: AppIcons.noteVoice,
                    label: AppStrings.noteAddVoice,
                    onPressed: _isBusy ? null : _recordVoice,
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: TextField(
                  controller: _field,
                  focusNode: _focus,
                  maxLines: null,
                  expands: true,
                  textAlignVertical: TextAlignVertical.top,
                  textCapitalization: TextCapitalization.sentences,
                  style: text.bodyLarge,
                  cursorColor: palette.onSurface,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: AppStrings.noteHintLong,
                    hintStyle: text.bodyLarge?.copyWith(
                      color: palette.onSurfaceMuted,
                    ),
                    border: InputBorder.none,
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
              child: Row(
                children: <Widget>[
                  AppTextAction(
                    label: AppStrings.cancel,
                    onPressed: _isBusy
                        ? null
                        : () => Navigator.of(context).pop(false),
                  ),
                  const Spacer(),
                  AppButton(
                    label: AppStrings.save,
                    // Disabled until there is something to save, rather than saving
                    // whitespace and looking like it worked.
                    onPressed: _field.text.trim().isEmpty ? null : _save,
                    isBusy: _isBusy,
                    expand: false,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
