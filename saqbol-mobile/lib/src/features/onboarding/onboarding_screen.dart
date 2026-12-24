import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/strings.dart';
import '../../shared/app_theme.dart';
import '../../shared/brand.dart';
import '../../shared/family_illustration.dart';
import '../../shared/locale_switcher.dart';
import '../../shared/saq_icons.dart';
import '../../shared/saq_widgets.dart';
import 'onboarding_controller.dart';

/// Three steps: what SaqBol is, what it does, and consent to send message text
/// to the server. The last step cannot be skipped.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pages = PageController();
  int _page = 0;
  bool _consent = false;

  static const _last = 2;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _goTo(int page) {
    _pages.animateToPage(page, duration: const Duration(milliseconds: 380), curve: Curves.easeOutCubic);
  }

  Future<void> _finish() async {
    HapticFeedback.mediumImpact();
    await ref.read(onboardingControllerProvider.notifier).finish();
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(stringsProvider);
    final c = context.saq;
    final last = _page == _last;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(Gap.screen, Gap.m, Gap.screen, 0),
              child: SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: Gap.m,
                  runSpacing: Gap.m,
                  children: [SaqWordmark(), LocaleSwitcher()],
                ),
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pages,
                onPageChanged: (page) => setState(() => _page = page),
                children: [
                  _HeroPage(title: strings.onbTitle1, body: strings.onbBody1),
                  _FeaturesPage(strings: strings),
                  _ConsentPage(
                    strings: strings,
                    consent: _consent,
                    onChanged: (value) => setState(() => _consent = value),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(Gap.screen, Gap.s, Gap.screen, Gap.l),
              child: Row(
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: last
                          ? const SizedBox.shrink()
                          : TextButton(
                              style: TextButton.styleFrom(padding: EdgeInsets.zero),
                              onPressed: () => _goTo(_last),
                              child: FittedBox(fit: BoxFit.scaleDown, child: Text(strings.onbSkip)),
                            ),
                    ),
                  ),
                  ExcludeSemantics(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var i = 0; i <= _last; i++)
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            width: i == _page ? 24 : 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: i == _page ? c.brand : c.borderCard,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: FilledButton(
                        style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: Gap.xl)),
                        onPressed: !last ? () => _goTo(_page + 1) : (_consent ? _finish : null),
                        child: FittedBox(fit: BoxFit.scaleDown, child: Text(!last ? strings.onbNext : strings.onbStart)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroPage extends StatelessWidget {
  const _HeroPage({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(Gap.screen, Gap.screen, Gap.screen, Gap.screen),
      children: [
        const FamilyIllustration(),
        const SizedBox(height: Gap.screen),
        Semantics(header: true, child: Text(title, style: text.title)),
        const SizedBox(height: Gap.m),
        Text(body, style: text.body.copyWith(color: context.saq.textSecondary)),
      ],
    );
  }
}

class _FeaturesPage extends StatelessWidget {
  const _FeaturesPage({required this.strings});

  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final c = context.saq;
    final text = Theme.of(context).textTheme;
    final features = [
      (SaqIcons.message, strings.onbFeature1Title, strings.onbFeature1Body),
      (SaqIcons.shield, strings.onbFeature2Title, strings.onbFeature2Body),
      (SaqIcons.phone, strings.onbFeature3Title, strings.onbFeature3Body),
    ];
    return ListView(
      padding: const EdgeInsets.all(Gap.screen),
      children: [
        Semantics(header: true, child: Text(strings.onbTitle2, style: text.title)),
        const SizedBox(height: Gap.screen),
        for (final (icon, title, body) in features) ...[
          SaqCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconCircle(icon: icon, background: c.brandTint, color: c.brand),
                const SizedBox(width: Gap.m),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: text.bodyBold),
                      const SizedBox(height: 2),
                      Text(body, style: text.small.copyWith(color: c.textSecondary)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: Gap.m),
        ],
      ],
    );
  }
}

class _ConsentPage extends StatelessWidget {
  const _ConsentPage({required this.strings, required this.consent, required this.onChanged});

  final AppStrings strings;
  final bool consent;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.saq;
    final text = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(Gap.screen),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: IconCircle(icon: SaqIcons.lock, background: c.brandTint, color: c.brand, size: 64, iconSize: 32),
        ),
        const SizedBox(height: Gap.screen),
        Semantics(header: true, child: Text(strings.onbTitle3, style: text.title)),
        const SizedBox(height: Gap.m),
        Text(strings.onbBody3, style: text.body.copyWith(color: c.textSecondary)),
        const SizedBox(height: Gap.screen),
        SaqCard(
          padding: const EdgeInsets.symmetric(horizontal: Gap.l, vertical: Gap.s),
          child: SaqCheckbox(value: consent, onChanged: onChanged, label: strings.onbConsent),
        ),
        const SizedBox(height: Gap.l),
        const AiNote(),
      ],
    );
  }
}
