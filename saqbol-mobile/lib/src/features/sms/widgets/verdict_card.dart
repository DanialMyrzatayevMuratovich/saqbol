import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../core/strings.dart';
import '../../../shared/app_theme.dart';
import '../../../shared/saq_icons.dart';
import '../../../shared/saq_widgets.dart';
import '../../../shared/verdict_style.dart';
import '../sms_models.dart';
import 'highlighted_message.dart';

/// The verdict at the top of a result: the verdict tint with a 6 pt stripe of
/// the verdict colour on the left, a 32 pt icon and the word, the scam risk
/// with an 8 pt bar, and the scheme chip («Под видом банка»).
class VerdictCard extends ConsumerWidget {
  const VerdictCard({super.key, required this.verdict, required this.probability, this.category = ''});

  final String verdict;

  /// Scam probability, 0…1.
  final double probability;
  final String category;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(stringsProvider);
    final style = VerdictStyle.of(context, verdict);
    final text = Theme.of(context).textTheme;
    final percent = (probability * 100).round();

    return Container(
      decoration: BoxDecoration(color: style.tint, borderRadius: BorderRadius.circular(Radii.card)),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(left: 0, top: 0, bottom: 0, width: 6, child: ColoredBox(color: style.color)),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(style.icon, color: style.color, size: 32),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(strings.verdictLabel(verdict), style: text.verdict.copyWith(color: style.color)),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                // Labelled as a risk, so 39% on a safe message is not read as “39% safe”.
                Row(
                  children: [
                    Expanded(child: Text(strings.riskTitle, style: text.body)),
                    const SizedBox(width: Gap.s),
                    Text('$percent%', style: text.bodyBold.copyWith(color: style.color)),
                  ],
                ),
                const SizedBox(height: 6),
                RiskBar(value: probability, color: style.color),
                if (category.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  VerdictBadge(verdict: verdict, label: strings.categoryLabel(category)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 8 pt bar: a card-coloured track filled to [value] with [color].
class RiskBar extends StatelessWidget {
  const RiskBar({super.key, required this.value, required this.color});

  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final fraction = value.clamp(0.0, 1.0);
    return ExcludeSemantics(
      child: Container(
        height: 8,
        decoration: BoxDecoration(color: context.saq.surfaceCard, borderRadius: BorderRadius.circular(4)),
        alignment: Alignment.centerLeft,
        child: LayoutBuilder(
          builder: (context, constraints) => Container(
            // Never thinner than a dot, so 0–2% still shows where the bar starts.
            width: (constraints.maxWidth * fraction).clamp(8.0, constraints.maxWidth),
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4)),
          ),
        ),
      ),
    );
  }
}

/// «Что делать»: a lightbulb in the brand colour and one concrete step.
class AdviceCard extends ConsumerWidget {
  const AdviceCard({super.key, required this.advice});

  final String advice;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    return SaqCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(SaqIcons.lightbulb, color: context.saq.brand, size: 24),
              const SizedBox(width: Gap.s),
              Expanded(child: Text(ref.watch(stringsProvider).whatToDo, style: text.bodyBold)),
            ],
          ),
          const SizedBox(height: Gap.s),
          Text(advice, style: text.body),
        ],
      ),
    );
  }
}

/// The user's answer to a verdict. Scam and suspicious: «Да, это мошенники»
/// and «Ложная тревога». Safe: only «Это мошенники», since there is no alarm
/// to call false.
class FeedbackButtons extends ConsumerStatefulWidget {
  const FeedbackButtons({super.key, required this.messageId, required this.verdict});

  final String messageId;
  final String verdict;

  @override
  ConsumerState<FeedbackButtons> createState() => _FeedbackButtonsState();
}

class _FeedbackButtonsState extends ConsumerState<FeedbackButtons> {
  String? _submittedFeedback;
  bool _sending = false;

  Future<void> _submit(String feedback) async {
    HapticFeedback.selectionClick();
    setState(() => _sending = true);
    try {
      await ref.read(reportsRepositoryProvider).submit(messageId: widget.messageId, feedback: feedback);
      setState(() => _submittedFeedback = feedback);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ref.read(stringsProvider).feedbackFailed)));
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.messageId.isEmpty) return const SizedBox.shrink();
    final strings = ref.watch(stringsProvider);
    final c = context.saq;
    final text = Theme.of(context).textTheme;

    if (_submittedFeedback != null) {
      return Row(
        children: [
          Icon(SaqIcons.safe, color: c.safe, size: 22),
          const SizedBox(width: Gap.s),
          Expanded(child: Text(strings.feedbackThanks, style: text.small.copyWith(color: c.textSecondary))),
        ],
      );
    }

    Widget button(String label, String feedback) => SaqButton(
          kind: SaqButtonKind.outline,
          label: label,
          textStyle: text.smallBold,
          onPressed: _sending ? null : () => _submit(feedback),
        );

    if (widget.verdict == 'safe') return button(strings.feedbackScamOnSafe, 'confirmed');
    return Row(
      children: [
        Expanded(child: button(strings.feedbackScam, 'confirmed')),
        const SizedBox(width: Gap.m),
        Expanded(child: button(strings.feedbackFalse, 'false_positive')),
      ],
    );
  }
}

/// A checked message: what it is, why, what to do, and the user's answer.
class VerdictResult extends ConsumerWidget {
  const VerdictResult({super.key, required this.result, this.sender = ''});

  final SmsCheckResult result;
  final String sender;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(stringsProvider);
    final c = context.saq;
    final advice = strings.advice(result.category, result.advice);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        VerdictCard(verdict: result.verdict, probability: result.probability, category: result.category),
        const SizedBox(height: Gap.m),
        MessageCard(text: result.originalText, triggers: result.triggers, sender: sender),
        if (advice.isNotEmpty) ...[
          const SizedBox(height: Gap.m),
          AdviceCard(advice: advice),
        ],
        const SizedBox(height: Gap.m),
        FeedbackButtons(messageId: result.messageId, verdict: result.verdict),
        const SizedBox(height: Gap.m),
        const AiNote(),
        if (result.modelVersion.isNotEmpty) ...[
          const SizedBox(height: Gap.s),
          Text(
            strings.modelVersion(result.modelVersion),
            style: Theme.of(context).textTheme.small.copyWith(color: c.textSecondary, fontSize: 13),
          ),
        ],
      ],
    );
  }
}
