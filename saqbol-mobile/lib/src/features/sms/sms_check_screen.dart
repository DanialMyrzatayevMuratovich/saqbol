import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/strings.dart';
import '../../shared/app_theme.dart';
import '../../shared/saq_icons.dart';
import '../../shared/saq_widgets.dart';
import '../home/shell_tab.dart';
import 'sms_controller.dart';
import 'sms_models.dart';
import 'widgets/verdict_card.dart';

/// The longest text the backend accepts for one check.
const kMaxSmsLength = 4000;

/// Paste a message, check it, and read the verdict on its own “Result” page.
/// Back on that page returns to the form with the text still in it.
class SmsCheckScreen extends ConsumerStatefulWidget {
  const SmsCheckScreen({super.key});

  @override
  ConsumerState<SmsCheckScreen> createState() => _SmsCheckScreenState();
}

class _SmsCheckScreenState extends ConsumerState<SmsCheckScreen> {
  final _textController = TextEditingController();
  final _senderController = TextEditingController();
  final _textFocus = FocusNode();

  /// The sender as it was when the shown result was asked for.
  String _checkedSender = '';

  @override
  void initState() {
    super.initState();
    _textController.addListener(() => setState(() {}));
    _textFocus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _textController.dispose();
    _senderController.dispose();
    _textFocus.dispose();
    super.dispose();
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final pasted = data?.text?.trim() ?? '';
    if (pasted.isEmpty) return;
    HapticFeedback.selectionClick();
    _textController.text = pasted;
    _textController.selection = TextSelection.collapsed(offset: pasted.length);
  }

  void _clear() {
    _textController.clear();
    _senderController.clear();
    ref.read(smsControllerProvider.notifier).reset();
  }

  void _submit() {
    final text = _textController.text.trim();
    if (text.isEmpty) return;
    FocusScope.of(context).unfocus();
    HapticFeedback.lightImpact();
    _checkedSender = _senderController.text.trim();
    ref.read(smsControllerProvider.notifier).check(text: text, sourceNumber: _checkedSender);
  }

  /// Leaves the result; the form keeps what was typed.
  void _back() => ref.read(smsControllerProvider.notifier).reset();

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(smsControllerProvider);
    final strings = ref.watch(stringsProvider);
    final result = state.valueOrNull;
    final onThisTab = ref.watch(shellTabProvider) == ShellTab.check;

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      child: result != null
          ? PopScope(
              key: const ValueKey('result'),
              // System back on the result goes back to the form, but only while
              // this tab is the one on screen.
              canPop: !onThisTab,
              onPopInvokedWithResult: (didPop, _) {
                if (!didPop) _back();
              },
              child: _ResultPage(result: result, sender: _checkedSender, strings: strings, onBack: _back),
            )
          : _form(context, state, strings),
    );
  }

  Widget _form(BuildContext context, AsyncValue<SmsCheckResult?> state, AppStrings strings) {
    final c = context.saq;
    final text = Theme.of(context).textTheme;
    final hasText = _textController.text.trim().isNotEmpty;
    final length = _textController.text.characters.length;
    final focused = _textFocus.hasFocus;

    return ScrollWithBottom(
      key: const ValueKey('form'),
      items: [
        ScreenTitle(strings.smsTitle, subtitle: strings.checkIntro),
        // The field with its counter inside, as one bordered box.
        GestureDetector(
          onTap: _textFocus.requestFocus,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.all(Gap.l),
            decoration: BoxDecoration(
              color: c.surfaceCard,
              borderRadius: BorderRadius.circular(Radii.field),
              border: Border.all(color: focused ? c.brand : c.borderField, width: focused ? 2 : 1),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _textController,
                  focusNode: _textFocus,
                  minLines: 4,
                  maxLines: 10,
                  style: text.body,
                  // The box around it is the field's edge.
                  decoration: InputDecoration(
                    isCollapsed: true,
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                    hintText: strings.smsHint,
                    hintStyle: text.body.copyWith(color: c.textSecondary),
                  ),
                ),
                const SizedBox(height: Gap.s),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    '$length / $kMaxSmsLength',
                    style: text.small.copyWith(color: length > kMaxSmsLength ? c.scam : c.textSecondary),
                  ),
                ),
              ],
            ),
          ),
        ),
        Row(
          children: [
            Expanded(
              child: SaqButton(kind: SaqButtonKind.outline, icon: SaqIcons.paste, label: strings.paste, onPressed: _paste),
            ),
            const SizedBox(width: Gap.m),
            Expanded(
              child: SaqButton(
                kind: SaqButtonKind.outline,
                icon: SaqIcons.clear,
                label: strings.clear,
                onPressed: hasText || _senderController.text.isNotEmpty ? _clear : null,
              ),
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(strings.senderLabel, style: text.smallBold.copyWith(color: c.textSecondary)),
            const SizedBox(height: 6),
            TextField(
              controller: _senderController,
              keyboardType: TextInputType.phone,
              style: text.body,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(hintText: '+7 XXX XXX XX XX'),
            ),
          ],
        ),
        InfoBox(icon: SaqIcons.lightbulb, child: Text(strings.copyHint)),
        if (state.hasError) _ErrorBox(message: state.error.toString()),
      ],
      bottom: SaqButton(
        label: strings.checkButton,
        loading: state.isLoading,
        onPressed: hasText ? _submit : null,
      ),
    );
  }
}

class _ErrorBox extends StatelessWidget {
  const _ErrorBox({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final c = context.saq;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: c.scamTint, borderRadius: BorderRadius.circular(Radii.card)),
      child: Row(
        children: [
          Icon(SaqIcons.offline, color: c.scam),
          const SizedBox(width: Gap.m),
          Expanded(child: Text(message, style: Theme.of(context).textTheme.small)),
        ],
      ),
    );
  }
}

/// «‹ Проверка · Результат» and the verdict.
class _ResultPage extends StatelessWidget {
  const _ResultPage({required this.result, required this.sender, required this.strings, required this.onBack});

  final SmsCheckResult result;
  final String sender;
  final AppStrings strings;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final c = context.saq;
    final text = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(Gap.screen, Gap.xs, Gap.screen, Gap.xl),
      children: [
        SizedBox(
          height: kMinTapTarget,
          child: NavigationToolbar(
            middleSpacing: Gap.s,
            leading: Semantics(
              button: true,
              child: InkWell(
                onTap: onBack,
                borderRadius: BorderRadius.circular(Radii.field),
                child: Padding(
                  padding: const EdgeInsets.only(right: Gap.s),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Transform.translate(
                        offset: const Offset(-6, 0),
                        child: Icon(SaqIcons.chevronLeft, color: c.brand, size: 30),
                      ),
                      Text(strings.tabSms, style: text.body.copyWith(color: c.brand)),
                    ],
                  ),
                ),
              ),
            ),
            middle: Semantics(
              header: true,
              child: Text(strings.resultTitle, style: text.bodyBold, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ),
        ),
        const SizedBox(height: Gap.m),
        VerdictResult(result: result, sender: sender),
      ],
    );
  }
}
