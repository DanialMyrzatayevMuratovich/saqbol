import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/strings.dart';
import '../../shared/app_theme.dart';
import '../../shared/saq_icons.dart';
import '../../shared/saq_widgets.dart';
import '../../shared/verdict_style.dart';
import 'call_alert_screen.dart';
import 'voice_controller.dart';

/// Live call analysis: how long the check runs, the risk on a calm /
/// suspicious / dangerous scale, the recognised text, and a full-screen alert
/// when the conversation looks like a scam.
class VoiceScreen extends ConsumerStatefulWidget {
  const VoiceScreen({super.key});

  @override
  ConsumerState<VoiceScreen> createState() => _VoiceScreenState();
}

class _VoiceScreenState extends ConsumerState<VoiceScreen> {
  final _fragmentController = TextEditingController();

  /// When the running check started, for the «01:24» timer. Kept here: the
  /// timer is only for the screen.
  DateTime? _startedAt;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    if (ref.read(voiceControllerProvider).active) _startTimer();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _fragmentController.dispose();
    super.dispose();
  }

  void _startTimer() {
    _startedAt = DateTime.now();
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  void _stopTimer() {
    _ticker?.cancel();
    _ticker = null;
    _startedAt = null;
  }

  void _sendFragment() {
    final text = _fragmentController.text.trim();
    if (text.isEmpty) return;
    ref.read(voiceControllerProvider.notifier).sendManualFragment(text);
    _fragmentController.clear();
  }

  void _toggle(VoiceState state) {
    HapticFeedback.mediumImpact();
    final controller = ref.read(voiceControllerProvider.notifier);
    state.active ? controller.stop() : controller.start();
  }

  String _elapsed() {
    final started = _startedAt;
    if (started == null) return '00:00';
    final seconds = DateTime.now().difference(started).inSeconds;
    String two(int n) => n.toString().padLeft(2, '0');
    final h = seconds ~/ 3600;
    final m = (seconds % 3600) ~/ 60;
    return h > 0 ? '$h:${two(m)}:${two(seconds % 60)}' : '${two(m)}:${two(seconds % 60)}';
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(voiceControllerProvider);
    final strings = ref.watch(stringsProvider);
    final c = context.saq;
    final text = Theme.of(context).textTheme;

    ref.listen<VoiceState>(voiceControllerProvider, (previous, next) {
      if (next.alerted && !(previous?.alerted ?? false)) {
        Navigator.of(context).push(MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => const CallAlertScreen()));
      }
      if (next.active && !(previous?.active ?? false)) _startTimer();
      if (!next.active && (previous?.active ?? false)) _stopTimer();
    });

    return ScrollWithBottom(
      items: [
        ScreenTitle(strings.callScreenTitle, subtitle: state.active ? null : strings.callIntro),
        if (state.active) _LiveRow(listening: state.listening, label: '${strings.callInProgress} · ${_elapsed()}'),
        if (state.error != null) Text(state.error!, style: text.small.copyWith(color: c.scam)),
        if (state.active)
          SaqCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                RiskScale(probability: state.probability, verdict: state.verdict),
                if (state.triggers.isNotEmpty) ...[
                  const SizedBox(height: Gap.l),
                  SectionLabel(strings.alertReasons),
                  const SizedBox(height: Gap.s),
                  Wrap(
                    spacing: Gap.s,
                    runSpacing: Gap.s,
                    children: [for (final trigger in state.triggers) VerdictBadge(verdict: state.verdict, label: trigger)],
                  ),
                ],
              ],
            ),
          ),
        if (state.transcript.isNotEmpty)
          SaqCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionLabel(strings.transcript),
                const SizedBox(height: Gap.s),
                Text(state.transcript, style: text.body),
              ],
            ),
          ),
        Row(
          children: [
            Icon(SaqIcons.globe, size: 20, color: c.textSecondary),
            const SizedBox(width: Gap.s),
            Expanded(child: Text(strings.speechLanguageNote, style: text.small.copyWith(color: c.textSecondary))),
          ],
        ),
        if (state.active)
          SaqCard(
            padding: EdgeInsets.zero,
            child: ExpansionTile(
              shape: const Border(),
              collapsedShape: const Border(),
              leading: Icon(SaqIcons.keyboard, color: c.textSecondary),
              title: Text(strings.manualFragment, style: text.small),
              childrenPadding: const EdgeInsets.fromLTRB(Gap.l, 0, Gap.l, Gap.l),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _fragmentController,
                        onSubmitted: (_) => _sendFragment(),
                        decoration: const InputDecoration(isDense: true),
                      ),
                    ),
                    const SizedBox(width: Gap.s),
                    IconButton.filled(
                      onPressed: _sendFragment,
                      icon: const Icon(SaqIcons.send),
                      style: IconButton.styleFrom(minimumSize: const Size(kMinTapTarget + 4, kMinTapTarget + 4)),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
      bottom: state.active
          ? SaqButton(
              kind: SaqButtonKind.outline,
              icon: SaqIcons.stop,
              label: strings.stopCheck,
              height: kButtonStopHeight,
              radius: 18,
              borderWidth: 2,
              onPressed: () => _toggle(state),
            )
          : SaqButton(
              icon: SaqIcons.mic,
              label: strings.startListening,
              height: kButtonStopHeight,
              radius: 18,
              onPressed: () => _toggle(state),
            ),
    );
  }
}

/// A brand dot that pulses while the phone is hearing the call.
class _LiveRow extends StatefulWidget {
  const _LiveRow({required this.listening, required this.label});

  final bool listening;
  final String label;

  @override
  State<_LiveRow> createState() => _LiveRowState();
}

class _LiveRowState extends State<_LiveRow> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200));

  @override
  void initState() {
    super.initState();
    if (widget.listening) _pulse.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(_LiveRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.listening && !_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    } else if (!widget.listening && _pulse.isAnimating) {
      _pulse.stop();
      _pulse.value = 1;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.saq;
    return Semantics(
      liveRegion: true,
      child: Row(
        children: [
          Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: c.brandTint, shape: BoxShape.circle),
            child: FadeTransition(
              opacity: Tween(begin: 0.45, end: 1.0).animate(_pulse),
              child: Container(width: 12, height: 12, decoration: BoxDecoration(color: c.brand, shape: BoxShape.circle)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(widget.label, style: Theme.of(context).textTheme.bodyBold)),
        ],
      ),
    );
  }
}

/// Three equal parts in the verdict colours with «Спокойно / Подозрительно /
/// Опасно» under them, and the current risk next to a ring in the colour of
/// the current verdict.
class RiskScale extends ConsumerWidget {
  const RiskScale({super.key, required this.probability, required this.verdict});

  final double probability;
  final String verdict;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(stringsProvider);
    final c = context.saq;
    final text = Theme.of(context).textTheme;
    final ring = VerdictStyle.of(context, verdict).color;
    final percent = (probability * 100).round();

    Widget part(Color color, BorderRadius radius) =>
        Expanded(child: Container(height: 10, decoration: BoxDecoration(color: color, borderRadius: radius)));
    Widget label(String value, Color color, Alignment alignment) => Expanded(
          child: Align(
            alignment: alignment,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(value, maxLines: 1, style: text.smallBold.copyWith(color: color)),
            ),
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(
          child: Column(
            children: [
              Row(
                children: [
                  part(c.safe, const BorderRadius.horizontal(left: Radius.circular(5))),
                  const SizedBox(width: 3),
                  part(c.suspicious, BorderRadius.zero),
                  const SizedBox(width: 3),
                  part(c.scam, const BorderRadius.horizontal(right: Radius.circular(5))),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  label(strings.scaleCalm, c.safe, Alignment.centerLeft),
                  const SizedBox(width: Gap.xs),
                  label(strings.verdictLabel('suspicious'), c.suspicious, Alignment.center),
                  const SizedBox(width: Gap.xs),
                  label(strings.scaleDanger, c.scam, Alignment.centerRight),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Container(
              key: const ValueKey('risk-ring'),
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: c.surfaceCard,
                shape: BoxShape.circle,
                border: Border.all(color: ring, width: 4),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(strings.riskLabel(percent), style: text.bodyBold)),
          ],
        ),
      ],
    );
  }
}
