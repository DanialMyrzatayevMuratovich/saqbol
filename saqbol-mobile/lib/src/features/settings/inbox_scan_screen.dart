import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/strings.dart';
import '../../shared/app_theme.dart';
import '../../shared/saq_icons.dart';
import '../../shared/saq_widgets.dart';
import '../guard/guard_controller.dart';
import '../sms/widgets/verdict_card.dart';

/// Checks the messages already on the phone and lists only the dangerous ones.
/// The scan starts as soon as the screen opens.
class InboxScanScreen extends ConsumerStatefulWidget {
  const InboxScanScreen({super.key});

  @override
  ConsumerState<InboxScanScreen> createState() => _InboxScanScreenState();
}

class _InboxScanScreenState extends ConsumerState<InboxScanScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (ref.read(guardControllerProvider).status != GuardStatus.scanning) {
        ref.read(guardControllerProvider.notifier).scanInbox();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(stringsProvider);
    final state = ref.watch(guardControllerProvider);
    final controller = ref.read(guardControllerProvider.notifier);
    final c = context.saq;
    final text = Theme.of(context).textTheme;
    final scanning = state.status == GuardStatus.scanning;

    return Scaffold(
      appBar: AppBar(title: Text(strings.guardScanButton)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Gap.screen, Gap.s, Gap.screen, Gap.xl),
        children: [
          if (state.status == GuardStatus.needsPermission)
            SaqCard(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(strings.guardPermissionTitle, style: text.bodyBold),
                    const SizedBox(height: Gap.s),
                    Text(strings.guardPermissionBody, style: text.small),
                    const SizedBox(height: Gap.m),
                    FilledButton(
                      onPressed: () async {
                        await controller.requestPermission();
                        if (ref.read(guardControllerProvider).status != GuardStatus.needsPermission) {
                          await controller.scanInbox();
                        }
                      },
                      child: Text(strings.guardPermissionGrant),
                    ),
                  ],
                ),
            )
          else ...[
            SaqCard(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        switch (state.status) {
                          GuardStatus.failed => Icon(SaqIcons.scam, color: c.scam),
                          GuardStatus.ready => Icon(SaqIcons.safe, color: c.safe),
                          _ => Icon(SaqIcons.search, color: c.brand),
                        },
                        const SizedBox(width: Gap.m),
                        Expanded(child: Text(strings.scanInboxSubtitle, style: text.small)),
                        Text('${state.scanned} / ${state.total}', style: text.smallBold),
                      ],
                    ),
                    const SizedBox(height: Gap.m),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        minHeight: 8,
                        value: scanning && state.total == 0 ? null : (state.total == 0 ? 1 : state.scanned / state.total),
                        backgroundColor: c.brandTint,
                      ),
                    ),
                  ],
                ),
            ),
            if (state.status == GuardStatus.failed) ...[
              const SizedBox(height: Gap.m),
              Text(state.error ?? strings.guardScanFailed, style: text.small.copyWith(color: c.scam)),
            ],
            if (!scanning) ...[
              const SizedBox(height: Gap.s),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: controller.scanInbox,
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text(strings.guardScanButton),
                ),
              ),
            ],
            const SizedBox(height: Gap.s),
            if (state.status == GuardStatus.ready && state.findings.isEmpty)
              SaqCard(
                padding: const EdgeInsets.all(Gap.screen),
                child: Row(
                  children: [
                    IconCircle(icon: SaqIcons.safe, background: c.safeTint, color: c.safe, size: 40, iconSize: 22),
                    const SizedBox(width: Gap.m),
                    Expanded(child: Text(strings.guardNothingFound, style: text.body)),
                  ],
                ),
              )
            else
              for (final finding in state.findings)
                Padding(
                  padding: const EdgeInsets.only(bottom: Gap.xl),
                  child: VerdictResult(result: finding),
                ),
          ],
        ],
      ),
    );
  }
}
