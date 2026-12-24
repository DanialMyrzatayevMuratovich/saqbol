import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/strings.dart';
import '../../shared/app_theme.dart';
import '../../shared/formatting.dart';
import '../../shared/saq_icons.dart';
import '../../shared/saq_widgets.dart';
import '../../shared/verdict_style.dart';
import 'history_models.dart';

/// Checks in one card, split by thin lines: a day in History, the latest
/// threats on Home.
class HistoryGroupCard extends StatelessWidget {
  const HistoryGroupCard({super.key, required this.items, this.relativeTime = true});

  final List<HistoryItem> items;

  /// «вчера» / «18.12» for older checks (Home); History groups by day and
  /// shows only the time.
  final bool relativeTime;

  @override
  Widget build(BuildContext context) {
    return SaqCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const Divider(),
            HistoryTile(item: items[i], relativeTime: relativeTime),
          ],
        ],
      ),
    );
  }
}

/// One check: a 40 pt verdict circle, the sender and the start of the message
/// on one line each, the time and the verdict word on the right. Tapping
/// opens the full text.
class HistoryTile extends ConsumerWidget {
  const HistoryTile({super.key, required this.item, this.relativeTime = true});

  final HistoryItem item;
  final bool relativeTime;

  String _who(AppStrings strings) => item.sourceNumber.isNotEmpty
      ? item.sourceNumber
      : (item.channel == 'call' ? strings.callTitle : strings.unknownSender);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(stringsProvider);
    final style = VerdictStyle.of(context, item.verdict);
    final c = context.saq;
    final text = Theme.of(context).textTheme;
    final time = relativeTime
        ? shortTime(item.createdAt, strings)
        : DateFormat('HH:mm').format(item.createdAt.toLocal());

    return InkWell(
      onTap: () => _showDetails(context, strings),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: Gap.m),
        child: Row(
          children: [
            VerdictAvatar(verdict: item.verdict),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (item.channel == 'call') ...[
                        Icon(SaqIcons.phone, size: 16, color: c.textSecondary),
                        const SizedBox(width: Gap.xs),
                      ],
                      Flexible(
                        child: Text(_who(strings), style: text.smallBold, maxLines: 1, overflow: TextOverflow.ellipsis),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item.text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.small.copyWith(color: c.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(width: Gap.s),
            // At most half the row, so very large text shrinks the verdict word
            // instead of pushing it off the screen.
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.45),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(time, maxLines: 1, style: text.small.copyWith(color: c.textSecondary)),
                  ),
                  const SizedBox(height: 2),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(strings.verdictLabel(item.verdict), maxLines: 1, style: text.smallBold.copyWith(color: style.color)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showDetails(BuildContext context, AppStrings strings) {
    final style = VerdictStyle.of(context, item.verdict);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      // Stays below the status bar; a long message scrolls inside the sheet.
      useSafeArea: true,
      builder: (context) {
        final c = context.saq;
        final text = Theme.of(context).textTheme;
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(Gap.screen, 0, Gap.screen, Gap.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    VerdictAvatar(verdict: item.verdict, size: 48),
                    const SizedBox(width: Gap.m),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(strings.verdictLabel(item.verdict), style: text.verdict.copyWith(color: style.color)),
                          Text(
                            strings.riskLabel((item.probability * 100).round()),
                            style: text.small.copyWith(color: c.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (item.category.isNotEmpty) ...[
                  const SizedBox(height: Gap.m),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: VerdictBadge(verdict: item.verdict, label: strings.categoryLabel(item.category)),
                  ),
                ],
                const SizedBox(height: Gap.l),
                Text(item.text, style: text.body),
                const SizedBox(height: Gap.m),
                if (item.sourceNumber.isNotEmpty)
                  Text(item.sourceNumber, style: text.small.copyWith(color: c.textSecondary)),
                Text(
                  DateFormat('dd.MM.yyyy HH:mm').format(item.createdAt.toLocal()),
                  style: text.small.copyWith(color: c.textSecondary),
                ),
                const SizedBox(height: Gap.l),
                const AiNote(),
              ],
            ),
          ),
        );
      },
    );
  }
}
