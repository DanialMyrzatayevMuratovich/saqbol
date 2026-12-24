import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/strings.dart';
import '../../shared/app_theme.dart';
import '../../shared/formatting.dart';
import '../../shared/saq_icons.dart';
import '../../shared/saq_widgets.dart';
import 'history_providers.dart';
import 'history_tile.dart';

/// Every check, newest first, grouped by day, with a verdict filter.
///
/// There is no SMS/calls switch: the history API returns checked messages only,
/// live call sessions are stored separately and are not listed yet.
class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  String _verdict = '';

  @override
  Widget build(BuildContext context) {
    final history = ref.watch(historyProvider);
    final strings = ref.watch(stringsProvider);
    final c = context.saq;
    final text = Theme.of(context).textTheme;

    Widget message(IconData icon, String label) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 64),
          child: Column(
            children: [
              Icon(icon, size: 48, color: c.textSecondary),
              const SizedBox(height: Gap.m),
              Text(label, textAlign: TextAlign.center, style: text.body.copyWith(color: c.textSecondary)),
            ],
          ),
        );

    final body = history.when(
      data: (items) {
        if (items.isEmpty) return [message(SaqIcons.inbox, strings.historyEmpty)];
        final days = groupByDay(filterHistory(items, verdict: _verdict));
        if (days.isEmpty) return [message(SaqIcons.filterOff, strings.nothingMatches)];
        return [
          for (final day in days) ...[
            const SizedBox(height: Gap.l),
            SectionLabel(dayLabel(day.day, strings)),
            const SizedBox(height: Gap.s),
            HistoryGroupCard(items: day.items, relativeTime: false),
          ],
        ];
      },
      loading: () => [const Padding(padding: EdgeInsets.all(Gap.xxl), child: Center(child: CircularProgressIndicator()))],
      error: (_, _) => [message(SaqIcons.offline, strings.historyLoadFailed)],
    );

    return RefreshIndicator(
      onRefresh: () => ref.refresh(historyProvider.future),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(0, Gap.m, 0, Gap.xl),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Gap.screen),
            child: ScreenTitle(strings.tabHistory),
          ),
          const SizedBox(height: Gap.l),
          // Scrolls sideways; the page edges stay aligned with the content.
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: Gap.screen),
            child: Row(
              children: [
                for (final verdict in const ['', 'scam', 'suspicious', 'safe']) ...[
                  if (verdict.isNotEmpty) const SizedBox(width: Gap.s),
                  _FilterChip(
                    label: verdict.isEmpty ? strings.filterAll : strings.verdictLabel(verdict),
                    selected: _verdict == verdict,
                    onTap: () => setState(() => _verdict = verdict),
                  ),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Gap.screen),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: body),
          ),
        ],
      ),
    );
  }
}

/// Selected: brand/tint with a check mark. Otherwise a card with a field edge.
class _FilterChip extends StatelessWidget {
  const _FilterChip({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.saq;
    final shape = StadiumBorder(side: BorderSide(color: selected ? c.brandTint : c.borderField));
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? c.brandTint : c.surfaceCard,
        shape: shape,
        child: InkWell(
          customBorder: shape,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: kMinTapTarget),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: Gap.s),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (selected) ...[Icon(SaqIcons.check, size: 16, color: c.brand), const SizedBox(width: 6)],
                  Text(
                    label,
                    style: Theme.of(context).textTheme.smallBold.copyWith(color: selected ? c.brand : c.textPrimary),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
