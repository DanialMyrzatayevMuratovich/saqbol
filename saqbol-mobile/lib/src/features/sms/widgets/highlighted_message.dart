import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/strings.dart';
import '../../../shared/app_theme.dart';
import '../../../shared/saq_widgets.dart';

/// Where the [triggers] occur in [text], case-insensitive, sorted and merged
/// where they overlap.
List<TextRange> highlightRanges(String text, List<String> triggers) {
  final lowered = text.toLowerCase();
  final matches = <TextRange>[];
  for (final trigger in triggers) {
    final needle = trigger.toLowerCase().trim();
    if (needle.isEmpty) continue;
    var index = lowered.indexOf(needle);
    while (index != -1) {
      matches.add(TextRange(start: index, end: index + needle.length));
      index = lowered.indexOf(needle, index + needle.length);
    }
  }
  matches.sort((a, b) => a.start.compareTo(b.start));
  final merged = <TextRange>[];
  for (final range in matches) {
    if (merged.isNotEmpty && range.start <= merged.last.end) {
      if (range.end > merged.last.end) {
        merged[merged.length - 1] = TextRange(start: merged.last.start, end: range.end);
      }
    } else {
      merged.add(range);
    }
  }
  return merged;
}

/// The message text with the phrases that raised concern on the marker colour,
/// rounded by 4 like a highlighter. The words keep the normal text colour
/// (text/primary on marker stays above 4.5:1) and wrap like the rest of the
/// text, because the marker is painted behind the line boxes.
class HighlightedMessage extends StatelessWidget {
  const HighlightedMessage({super.key, required this.text, required this.triggers, this.style});

  final String text;
  final List<String> triggers;

  /// Defaults to the body role.
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final base = DefaultTextStyle.of(context).style.merge(style ?? Theme.of(context).textTheme.body);
    final ranges = highlightRanges(text, triggers);
    final span = TextSpan(style: base, children: _spans(ranges));
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);

    return LayoutBuilder(
      builder: (context, constraints) => CustomPaint(
        painter: ranges.isEmpty
            ? null
            : _MarkerPainter(
                span: span,
                ranges: ranges,
                scaler: scaler,
                direction: direction,
                maxWidth: constraints.maxWidth,
                color: context.saq.marker,
              ),
        child: RichText(text: span, textScaler: scaler, textDirection: direction),
      ),
    );
  }

  List<InlineSpan> _spans(List<TextRange> ranges) {
    if (ranges.isEmpty) return [TextSpan(text: text)];
    final spans = <InlineSpan>[];
    var cursor = 0;
    for (final range in ranges) {
      if (range.start > cursor) spans.add(TextSpan(text: text.substring(cursor, range.start)));
      spans.add(TextSpan(text: text.substring(range.start, range.end)));
      cursor = range.end;
    }
    if (cursor < text.length) spans.add(TextSpan(text: text.substring(cursor)));
    return spans;
  }
}

class _MarkerPainter extends CustomPainter {
  _MarkerPainter({
    required this.span,
    required this.ranges,
    required this.scaler,
    required this.direction,
    required this.maxWidth,
    required this.color,
  });

  final TextSpan span;
  final List<TextRange> ranges;
  final TextScaler scaler;
  final TextDirection direction;
  final double maxWidth;
  final Color color;

  /// Rounded boxes behind each highlighted phrase, one per line it spans.
  List<RRect> boxes() {
    final painter = TextPainter(text: span, textDirection: direction, textScaler: scaler)..layout(maxWidth: maxWidth);
    final result = <RRect>[];
    for (final range in ranges) {
      final lines = <Rect>[];
      for (final box in painter.getBoxesForSelection(
        TextSelection(baseOffset: range.start, extentOffset: range.end),
        boxHeightStyle: ui.BoxHeightStyle.max,
      )) {
        final rect = box.toRect();
        // Join the pieces of one line into a single box.
        final same = lines.indexWhere((line) => (line.center.dy - rect.center.dy).abs() < 1);
        if (same == -1) {
          lines.add(rect);
        } else {
          lines[same] = lines[same].expandToInclude(rect);
        }
      }
      for (final line in lines) {
        result.add(RRect.fromRectAndRadius(
          Rect.fromLTRB(line.left - 3, line.top + 1, line.right + 3, line.bottom - 1),
          const Radius.circular(4),
        ));
      }
    }
    painter.dispose();
    return result;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    for (final box in boxes()) {
      canvas.drawRRect(box, paint);
    }
  }

  @override
  bool shouldRepaint(_MarkerPainter old) =>
      old.span != span || old.maxWidth != maxWidth || old.color != color || old.scaler != scaler;
}

/// The checked message in a card: the text with highlights, the sender under
/// it and, when something is highlighted, «Жёлтым выделено то, что насторожило».
class MessageCard extends ConsumerWidget {
  const MessageCard({super.key, required this.text, required this.triggers, this.sender = ''});

  final String text;
  final List<String> triggers;
  final String sender;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.saq;
    final textTheme = Theme.of(context).textTheme;
    final marked = highlightRanges(text, triggers).isNotEmpty;
    return SaqCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HighlightedMessage(text: text, triggers: triggers),
          if (sender.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(sender, style: textTheme.small.copyWith(color: c.textSecondary)),
          ],
          if (marked) ...[
            const SizedBox(height: 10),
            const Divider(),
            const SizedBox(height: 10),
            Row(
              children: [
                Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(color: c.marker, borderRadius: BorderRadius.circular(4)),
                ),
                const SizedBox(width: Gap.s),
                Expanded(
                  child: Text(
                    ref.watch(stringsProvider).markerCaption,
                    style: textTheme.small.copyWith(color: c.textSecondary),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
