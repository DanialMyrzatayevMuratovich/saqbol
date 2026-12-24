import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'saq_icons.dart';

/// Colour, tint and icon of a verdict in the current theme. The word that goes
/// with them is language dependent and comes from `AppStrings.verdictLabel`:
/// a verdict is always shown as colour + icon + word.
class VerdictStyle {
  const VerdictStyle({required this.color, required this.tint, required this.icon});

  final Color color;

  /// verdict/*-tint: the verdict card and the icon circles. [color] text keeps
  /// at least 4.5:1 on it.
  final Color tint;
  final IconData icon;

  static VerdictStyle of(BuildContext context, String verdict) {
    final c = context.saq;
    return switch (verdict) {
      'scam' => VerdictStyle(color: c.scam, tint: c.scamTint, icon: SaqIcons.scam),
      'suspicious' => VerdictStyle(color: c.suspicious, tint: c.suspiciousTint, icon: SaqIcons.suspicious),
      _ => VerdictStyle(color: c.safe, tint: c.safeTint, icon: SaqIcons.safe),
    };
  }
}

/// Outlined pill with a word in the verdict colour: the scheme chip on the
/// verdict card («Под видом банка») and the phrases heard in a call.
class VerdictBadge extends StatelessWidget {
  const VerdictBadge({super.key, required this.verdict, required this.label});

  final String verdict;
  final String label;

  @override
  Widget build(BuildContext context) {
    final style = VerdictStyle.of(context, verdict);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: context.saq.surfaceCard,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: style.color),
      ),
      child: Text(label, style: Theme.of(context).textTheme.smallBold.copyWith(color: style.color)),
    );
  }
}

/// Verdict icon in a tinted circle, 40 pt in lists.
class VerdictAvatar extends StatelessWidget {
  const VerdictAvatar({super.key, required this.verdict, this.size = 40});

  final String verdict;
  final double size;

  @override
  Widget build(BuildContext context) {
    final style = VerdictStyle.of(context, verdict);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: style.tint, shape: BoxShape.circle),
      child: Icon(style.icon, color: style.color, size: size * 0.55),
    );
  }
}
