import 'package:flutter/material.dart';

/// The mockup draws Lucide-style outline icons. These are their closest
/// built-in Material outline icons, so no icon package is needed. Screens use
/// these names, never `Icons.*` directly, so the set can be swapped in one
/// place.
class SaqIcons {
  const SaqIcons._();

  static const shield = Icons.verified_user_outlined;
  static const home = Icons.home_outlined;
  static const message = Icons.chat_bubble_outline_rounded;
  static const phone = Icons.call_outlined;
  static const history = Icons.schedule_rounded;
  static const settings = Icons.tune_rounded;
  static const scam = Icons.report_outlined;
  static const suspicious = Icons.warning_amber_rounded;
  static const safe = Icons.check_circle_outline_rounded;
  static const info = Icons.info_outline_rounded;
  static const lightbulb = Icons.lightbulb_outline_rounded;
  static const paste = Icons.content_paste_rounded;
  static const clear = Icons.close_rounded;
  static const mic = Icons.mic_none_rounded;
  static const stop = Icons.stop_circle_outlined;
  static const chevronRight = Icons.chevron_right_rounded;
  static const chevronLeft = Icons.chevron_left_rounded;
  static const eye = Icons.visibility_outlined;
  static const eyeOff = Icons.visibility_off_outlined;
  static const globe = Icons.language_rounded;
  static const lock = Icons.lock_outline_rounded;
  static const logout = Icons.logout_rounded;
  static const sun = Icons.light_mode_outlined;
  static const check = Icons.check_rounded;
  static const search = Icons.manage_search_rounded;
  static const keyboard = Icons.keyboard_outlined;
  static const send = Icons.send_rounded;
  static const offline = Icons.wifi_off_rounded;
  static const inbox = Icons.inbox_outlined;
  static const filterOff = Icons.filter_alt_off_outlined;
}
