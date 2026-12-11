import 'package:flutter/material.dart' show IconData, Icons;

/// Icons, named by role rather than by glyph.
///
/// A widget asks for [AppIcons.check], never for `Icons.check_rounded` — so the
/// icon set lives in one file instead of being sprinkled through `build`
/// methods. This is the "icons" category of the design system, and the same rule
/// applies: no inlined icon in a widget.
///
/// Material glyphs, not a third-party set. `back` and `add` were chosen by hand.
abstract final class AppIcons {
  /// Back. The iOS chevron: it reads as "up one level" rather than "move left".
  static const IconData back = Icons.arrow_back_ios_new;

  /// Create.
  static const IconData add = Icons.add;

  /// Sharing a progress card.
  static const IconData share = Icons.ios_share_rounded;

  /// A date.
  static const IconData calendar = Icons.calendar_today_rounded;

  /// A disclosure chevron — the row goes somewhere.
  static const IconData chevron = Icons.chevron_right_rounded;

  /// The mirror chevron, for stepping back a month.
  static const IconData chevronLeft = Icons.chevron_left_rounded;

  /// Settings.
  static const IconData settings = Icons.tune_rounded;

  /// The completion affordance on a habit row.
  static const IconData check = Icons.check_rounded;

  /// A slip on a quit habit.
  ///
  /// Deliberately not a tick. A quit habit's day is clean by default, so a check
  /// would claim credit for nothing happening — the only action here is
  /// *reporting* a slip.
  static const IconData slip = Icons.block;

  /// Decrement.
  static const IconData minus = Icons.remove_rounded;

  /// Dismiss a row's value.
  static const IconData close = Icons.close_rounded;

  /// Filing a habit away.
  static const IconData archive = Icons.archive_rounded;

  /// The home layout shapes.
  static const IconData layout = Icons.view_list_rounded;

  /// Writing a backup file.
  static const IconData backup = Icons.cloud_upload_rounded;

  /// Bringing a backup back.
  static const IconData restore = Icons.history_rounded;

  /// Deleting a habit.
  static const IconData delete = Icons.delete_rounded;

  /// Writing a note.
  static const IconData noteEdit = Icons.edit_note_rounded;

  /// A write in flight.
  static const IconData busy = Icons.refresh_rounded;

  /// Filing habits into groups.
  static const IconData categories = Icons.category_rounded;

  /// The app's language.
  static const IconData language = Icons.language_rounded;

  /// The source code home.
  static const IconData github = Icons.code_rounded;

  /// A coffee for the maker.
  static const IconData coffee = Icons.coffee_rounded;

  /// Your data stays yours.
  static const IconData privacy = Icons.shield_rounded;

  /// The licenses page.
  static const IconData licenses = Icons.description_rounded;

  /// A badge not yet earned.
  static const IconData lock = Icons.lock_rounded;

  /// Opening the badge ladder.
  static const IconData achievements = Icons.workspace_premium_rounded;

  /// Opening statistics.
  static const IconData chart = Icons.insights_rounded;

  /// Switching appearance.
  static const IconData appearance = Icons.contrast_rounded;

  /// Sending a written note.
  static const IconData noteSend = Icons.send_rounded;

  /// Attaching a photo.
  static const IconData notePhoto = Icons.add_a_photo_rounded;

  /// Recording a voice note.
  static const IconData noteVoice = Icons.mic_rounded;

  /// Stopping the current recording.
  static const IconData noteStop = Icons.stop_rounded;

  /// Playing a voice note.
  static const IconData play = Icons.play_arrow_rounded;

  /// Pausing playback.
  static const IconData pause = Icons.pause_rounded;

  /// The habit score figure.
  static const IconData gauge = Icons.speed_rounded;

  /// A hint that something can be explained.
  static const IconData info = Icons.info_outline_rounded;

  /// A failure or a warning.
  static const IconData failure = Icons.error_outline_rounded;

  // ── Milestones ────────────────────────────────────────────────────────────

  /// A streak crossing a threshold.
  ///
  /// A rising line, not a trophy. `emoji_events` is a cartoon cup in a rounded
  /// costume, and next to a typeset date it reads as a sticker. A trend line says
  /// the same thing — the run got longer — in the same visual language as the heat
  /// grids.
  static const IconData milestone = Icons.trending_up_rounded;

  /// The day tracking began. A mark on the timeline.
  static const IconData started = Icons.flag_rounded;

  /// Returning after a gap.
  static const IconData comeback = Icons.replay_rounded;

  /// A month with nothing missed.
  static const IconData perfectMonth = Icons.calendar_month_rounded;
}
