import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/strings.dart';
import '../../shared/app_theme.dart';
import '../../shared/saq_icons.dart';
import '../../shared/saq_widgets.dart';
import 'voice_controller.dart';

/// The trigger phrases worth showing in the alert: longest first, without
/// words already inside a shown phrase ("bank" next to "bank security"), at
/// most [max], so the advice below stays on screen.
List<String> topAlertReasons(List<String> triggers, {int max = 4}) {
  final sorted = triggers.toSet().toList()..sort((a, b) => b.length.compareTo(a.length));
  final picked = <String>[];
  for (final trigger in sorted) {
    final lower = trigger.toLowerCase();
    if (picked.any((shown) => shown.toLowerCase().contains(lower))) continue;
    picked.add(trigger);
    if (picked.length == max) break;
  }
  return picked;
}

/// Full-screen warning shown the moment a live call crosses the scam threshold.
/// The top third is solid verdict/scam with the warning; a sheet below says
/// what to do and holds the 72 pt button that ends the analysis.
class CallAlertScreen extends ConsumerWidget {
  const CallAlertScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(voiceControllerProvider);
    final strings = ref.watch(stringsProvider);
    final c = context.saq;
    final text = Theme.of(context).textTheme;
    final media = MediaQuery.of(context);
    final advice = strings.advice(state.category, state.advice);
    final percent = (state.probability * 100).round();
    final reasons = topAlertReasons(state.triggers);
    final onRed = c.onVerdict;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      // Status bar icons in the colour of the text on red.
      value: onRed.computeLuminance() > 0.5 ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: c.scam,
        body: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: ConstrainedBox(
                // The sheet starts at about 35 % of the screen, as on the mockup.
                constraints: BoxConstraints(minHeight: media.size.height * 0.35),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(Gap.screen, media.padding.top + Gap.m, Gap.screen, Gap.xl + Gap.s),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(SaqIcons.scam, color: onRed, size: 64),
                      const SizedBox(height: Gap.m),
                      Semantics(
                        liveRegion: true,
                        header: true,
                        child: Text(strings.alertTitle, style: text.title.copyWith(color: onRed)),
                      ),
                      const SizedBox(height: Gap.m),
                      Text(
                        [
                          strings.riskLabel(percent),
                          if (state.category.isNotEmpty) strings.categoryLabel(state.category),
                        ].join(' · '),
                        style: text.body.copyWith(color: onRed),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SliverFillRemaining(
              hasScrollBody: false,
              child: Container(
                padding: EdgeInsets.fromLTRB(Gap.screen, Gap.xl, Gap.screen, Gap.s + media.padding.bottom),
                decoration: BoxDecoration(
                  color: c.surfaceCard,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(Radii.sheet)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(strings.callScamWarning, style: text.lead),
                    if (reasons.isNotEmpty) ...[
                      const SizedBox(height: Gap.m),
                      SectionLabel(strings.alertReasons),
                      const SizedBox(height: 6),
                      for (final trigger in reasons)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(color: c.scam, shape: BoxShape.circle),
                              ),
                              const SizedBox(width: 10),
                              Expanded(child: Text('«$trigger»', style: text.body)),
                            ],
                          ),
                        ),
                    ],
                    if (advice.isNotEmpty) ...[
                      const SizedBox(height: Gap.m),
                      Container(
                        padding: const EdgeInsets.all(Gap.l),
                        decoration: BoxDecoration(color: c.scamTint, borderRadius: BorderRadius.circular(Radii.card)),
                        child: Text(advice, style: text.body),
                      ),
                    ],
                    const SizedBox(height: Gap.xl),
                    const Spacer(),
                    SaqButton(
                      kind: SaqButtonKind.danger,
                      icon: SaqIcons.stop,
                      label: strings.endAnalysis,
                      height: kButtonAlertHeight,
                      textStyle: text.lead,
                      onPressed: () {
                        ref.read(voiceControllerProvider.notifier).stop();
                        Navigator.of(context).pop();
                      },
                    ),
                    const SizedBox(height: Gap.s),
                    TextButton(
                      style: TextButton.styleFrom(minimumSize: const Size.fromHeight(kMinTapTarget)),
                      onPressed: () {
                        ref.read(voiceControllerProvider.notifier).dismissAlert();
                        Navigator.of(context).pop();
                      },
                      child: Text(strings.notScammer),
                    ),
                    const SizedBox(height: Gap.m),
                    const AiNote(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
