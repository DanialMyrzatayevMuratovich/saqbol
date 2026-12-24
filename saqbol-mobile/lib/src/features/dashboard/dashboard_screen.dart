import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/strings.dart';
import '../../shared/app_theme.dart';
import '../../shared/platform.dart';
import '../../shared/saq_icons.dart';
import '../../shared/saq_widgets.dart';
import '../guard/guard_controller.dart';
import '../history/history_models.dart';
import '../history/history_providers.dart';
import '../history/history_tile.dart';
import '../home/shell_tab.dart';

/// Home: how messages are protected, the two checks, what happened this week
/// and the latest threats. Every number here is counted by the server over the
/// user's whole history, not over the last page of it.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(stringsProvider);
    final guard = ref.watch(guardControllerProvider);
    final summary = ref.watch(historySummaryProvider);
    final text = Theme.of(context).textTheme;
    void go(ShellTab tab) => ref.read(shellTabProvider.notifier).go(tab);

    return RefreshIndicator(
      onRefresh: () => ref.refresh(historySummaryProvider.future),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(Gap.screen, Gap.m, Gap.screen, Gap.xl),
        children: [
          _Greeting(strings: strings),
          const SizedBox(height: Gap.m),
          // On iPhone nothing runs in the background: say so instead of
          // reporting protection as off.
          if (backgroundGuardAvailable)
            _GuardStatus(
              smsOn: guard.watching,
              callsOn: guard.callGuard,
              strings: strings,
              onTurnOn: () => go(ShellTab.settings),
            )
          else
            InfoBox(icon: SaqIcons.info, title: strings.onDemandTitle, child: Text(strings.onDemandBody)),
          const SizedBox(height: Gap.m),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _ActionTile(
                    icon: SaqIcons.message,
                    title: strings.tileSmsTitle,
                    body: strings.tileSmsBody,
                    filled: true,
                    onTap: () => go(ShellTab.check),
                  ),
                ),
                const SizedBox(width: Gap.m),
                Expanded(
                  child: _ActionTile(
                    icon: SaqIcons.phone,
                    title: strings.tileCallTitle,
                    body: strings.tileCallBody,
                    filled: false,
                    onTap: () => go(ShellTab.call),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: Gap.l),
          SectionLabel(strings.statsTitle),
          const SizedBox(height: Gap.s),
          _StatsCard(stats: summary.valueOrNull, strings: strings),
          const SizedBox(height: Gap.l),
          Row(
            children: [
              Expanded(child: Semantics(header: true, child: Text(strings.recentThreats, style: text.bodyBold))),
              TextButton(onPressed: () => go(ShellTab.history), child: Text(strings.seeAll)),
            ],
          ),
          const SizedBox(height: Gap.xs),
          summary.when(
            data: (summary) => _threats(context, summary.threats, strings),
            loading: () => const Center(child: Padding(padding: EdgeInsets.all(Gap.xl), child: CircularProgressIndicator())),
            error: (_, _) => Text(strings.historyLoadFailed, style: text.small.copyWith(color: context.saq.textSecondary)),
          ),
        ],
      ),
    );
  }

  Widget _threats(BuildContext context, List<HistoryItem> threats, AppStrings strings) {
    final c = context.saq;
    if (threats.isEmpty) {
      return SaqCard(
        padding: const EdgeInsets.all(Gap.screen),
        child: Row(
          children: [
            IconCircle(icon: SaqIcons.safe, background: c.safeTint, color: c.safe, size: 40, iconSize: 22),
            const SizedBox(width: Gap.m),
            Expanded(child: Text(strings.noThreats, style: Theme.of(context).textTheme.body)),
          ],
        ),
      );
    }
    return HistoryGroupCard(items: threats);
  }
}

class _Greeting extends StatelessWidget {
  const _Greeting({required this.strings});

  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final c = context.saq;
    // The API does not return the user's name, so the greeting has none and
    // the circle shows the shield instead of initials.
    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(strings.greeting, style: Theme.of(context).textTheme.title),
            ),
          ),
        ),
        const SizedBox(width: Gap.m),
        ExcludeSemantics(child: IconCircle(icon: SaqIcons.shield, background: c.brandTint, color: c.brand, size: 48)),
      ],
    );
  }
}

/// Android: are background SMS checks and call screening on.
class _GuardStatus extends StatelessWidget {
  const _GuardStatus({required this.smsOn, required this.callsOn, required this.strings, required this.onTurnOn});

  final bool smsOn;
  final bool callsOn;
  final AppStrings strings;
  final VoidCallback onTurnOn;

  @override
  Widget build(BuildContext context) {
    final c = context.saq;
    final text = Theme.of(context).textTheme;
    final full = smsOn && callsOn;
    final none = !smsOn && !callsOn;
    final title = full ? strings.protectedTitle : (none ? strings.offTitle : strings.partialTitle);
    final body = full ? strings.protectedBody : (none ? strings.offBody : strings.partialBody);
    final color = full ? c.safe : c.suspicious;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: full ? c.safeTint : c.suspiciousTint,
        borderRadius: BorderRadius.circular(Radii.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(full ? SaqIcons.safe : SaqIcons.suspicious, color: color, size: 22),
              const SizedBox(width: Gap.s),
              Expanded(child: Text(title, style: text.bodyBold)),
            ],
          ),
          const SizedBox(height: 6),
          Text(body, style: text.small),
          if (!full) ...[
            const SizedBox(height: Gap.m),
            SaqButton(label: strings.turnOn, icon: SaqIcons.shield, onPressed: onTurnOn, height: kButtonSecondaryHeight),
          ],
        ],
      ),
    );
  }
}

/// One of the two big tiles: about 152 pt high, radius 20, a 44 pt icon circle
/// on top, a two-line title and a hint. The SMS tile is filled with the brand
/// colour, the call tile is a card.
class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.title,
    required this.body,
    required this.filled,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String body;
  final bool filled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.saq;
    final text = Theme.of(context).textTheme;
    final foreground = filled ? c.onBrand : c.textPrimary;
    return Semantics(
      button: true,
      label: '${title.replaceAll('\n', ' ')}. $body',
      excludeSemantics: true,
      child: SaqCard(
        radius: Radii.tile,
        color: filled ? c.brand : c.surfaceCard,
        borderColor: filled ? Colors.transparent : null,
        padding: const EdgeInsets.all(14),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 152 - 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconCircle(
                icon: icon,
                background: filled ? c.brandPressed : c.brandTint,
                color: filled ? c.onBrand : c.brand,
              ),
              const SizedBox(height: Gap.m),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Two lines by its \n; on a narrow phone with large text the
                  // title shrinks rather than breaking «Проверить» mid-word.
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(title, style: text.bodyBold.copyWith(color: foreground)),
                  ),
                  const SizedBox(height: Gap.xs),
                  Text(body, style: text.small.copyWith(color: filled ? c.onBrand : c.textSecondary)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// «За 7 дней»: three numbers in one card, split by thin lines.
class _StatsCard extends StatelessWidget {
  const _StatsCard({required this.stats, required this.strings});

  final HistorySummary? stats;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final c = context.saq;
    final s = stats;
    Widget divider() => Container(width: 1, color: c.borderCard);
    return SaqCard(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: Gap.m),
      child: IntrinsicHeight(
        child: Row(
          children: [
            _Stat(value: s?.checked, label: strings.statChecked, color: c.textPrimary),
            divider(),
            _Stat(value: s?.scam, label: strings.verdictLabel('scam'), color: c.scam),
            divider(),
            _Stat(value: s?.suspicious, label: strings.verdictLabel('suspicious'), color: c.suspicious),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label, required this.color});

  /// Null while the summary loads.
  final int? value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = context.saq;
    final text = Theme.of(context).textTheme;
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Column(
          children: [
            if (value == null)
              Container(
                width: 36,
                height: 30,
                margin: const EdgeInsets.symmetric(vertical: 2),
                decoration: BoxDecoration(color: c.borderCard, borderRadius: BorderRadius.circular(8)),
              )
            else
              Text('$value', style: text.stat.copyWith(color: color)),
            const SizedBox(height: 2),
            // Shrinks rather than cuts long words like «Мошенничество».
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(label, maxLines: 1, style: text.caption),
            ),
          ],
        ),
      ),
    );
  }
}
