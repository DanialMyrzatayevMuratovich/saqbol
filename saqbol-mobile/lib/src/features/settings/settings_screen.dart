import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../core/strings.dart';
import '../../shared/app_theme.dart';
import '../../shared/platform.dart';
import '../../shared/saq_icons.dart';
import '../../shared/saq_widgets.dart';
import '../../shared/theme_controller.dart';
import '../auth/auth_controller.dart';
import '../guard/guard_controller.dart';
import 'inbox_scan_screen.dart';

/// Language names, each written in itself.
const _languageNames = {
  AppLocale.kk: 'Қазақша',
  AppLocale.ru: 'Русский',
  AppLocale.en: 'English',
};

/// Protection, appearance, the account and privacy, as cards of rows with a
/// 40 pt icon circle.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // The user may come back from system settings with a permission or the
  // call-screening role granted or revoked.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  void _refresh() {
    if (!backgroundGuardAvailable || !mounted) return;
    final controller = ref.read(guardControllerProvider.notifier);
    controller.refreshPermission();
    controller.refreshCallGuard();
  }

  Future<void> _pickLanguage(AppStrings strings) async {
    final current = ref.read(localeControllerProvider);
    final picked = await showModalBottomSheet<AppLocale>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final entry in _languageNames.entries)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: Gap.xl),
                title: Text(entry.value),
                trailing: entry.key == current ? Icon(SaqIcons.check, color: context.saq.brand) : null,
                selected: entry.key == current,
                onTap: () => Navigator.of(context).pop(entry.key),
              ),
            const SizedBox(height: Gap.m),
          ],
        ),
      ),
    );
    if (picked != null) ref.read(localeControllerProvider.notifier).select(picked);
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(stringsProvider);
    final guard = ref.watch(guardControllerProvider);
    final controller = ref.read(guardControllerProvider.notifier);
    final c = context.saq;
    final text = Theme.of(context).textTheme;
    final android = backgroundGuardAvailable;

    return ListView(
      padding: const EdgeInsets.fromLTRB(Gap.screen, Gap.m, Gap.screen, Gap.xl),
      children: [
        ScreenTitle(strings.tabSettings),
        const SizedBox(height: Gap.screen),
        // The API does not return the user's name or phone: the app itself
        // stands in for the profile.
        Row(
          children: [
            ExcludeSemantics(
              child: IconCircle(icon: SaqIcons.shield, background: c.brandTint, color: c.brand, size: 56, iconSize: 28),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('SaqBol', style: text.bodyBold),
                  Text(strings.profileSubtitle, style: text.small.copyWith(color: c.textSecondary)),
                ],
              ),
            ),
          ],
        ),
        if (android && guard.status == GuardStatus.needsPermission) ...[
          const SizedBox(height: Gap.screen),
          _PermissionCard(
            strings: strings,
            onGrant: controller.requestPermission,
            onOpenSettings: ref.read(smsReaderProvider).openSettings,
          ),
        ],
        _Section(
          title: strings.sectionProtection,
          rows: android
              ? [
                  _SettingsRow(
                    icon: SaqIcons.message,
                    title: strings.guardWatchTitle,
                    subtitle: strings.guardWatchSubtitle,
                    // Once registered, the platform listener cannot be detached,
                    // so this only ever turns on: a badge instead of a locked switch.
                    below: _ProtectionStatus(on: guard.watching, strings: strings, onTurnOn: controller.startWatching),
                  ),
                  _SettingsRow(
                    icon: SaqIcons.phone,
                    title: strings.guardCallTitle,
                    subtitle: strings.guardCallSubtitle,
                    below: _ProtectionStatus(on: guard.callGuard, strings: strings, onTurnOn: controller.enableCallGuard),
                  ),
                  _SettingsRow(
                    icon: SaqIcons.search,
                    title: strings.guardScanButton,
                    subtitle: strings.scanInboxSubtitle,
                    chevron: true,
                    onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const InboxScanScreen())),
                  ),
                ]
              : [
                  _SettingsRow(
                    icon: SaqIcons.info,
                    tint: c.surfaceBackground,
                    iconColor: c.textSecondary,
                    title: strings.autoSmsTitle,
                    subtitle: strings.autoSmsIphone,
                  ),
                ],
        ),
        _Section(
          title: strings.sectionAppearance,
          rows: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Gap.l, Gap.m, Gap.l, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      IconCircle(icon: SaqIcons.sun, background: c.brandTint, color: c.brand, size: 40, iconSize: 22),
                      const SizedBox(width: Gap.m),
                      Expanded(child: Text(strings.themeLabel, style: text.bodyBold)),
                    ],
                  ),
                  const SizedBox(height: Gap.m),
                  SaqSegmented<ThemeMode>(
                    expand: true,
                    background: c.surfaceBackground,
                    options: [
                      (ThemeMode.light, strings.themeLight),
                      (ThemeMode.dark, strings.themeDark),
                      (ThemeMode.system, strings.themeSystem),
                    ],
                    selected: ref.watch(themeControllerProvider),
                    onChanged: (mode) => ref.read(themeControllerProvider.notifier).select(mode),
                  ),
                ],
              ),
            ),
            _SettingsRow(
              icon: SaqIcons.globe,
              title: strings.languageLabel,
              subtitle: _languageNames[ref.watch(localeControllerProvider)],
              chevron: true,
              onTap: () => _pickLanguage(strings),
            ),
          ],
        ),
        _Section(
          title: strings.sectionAccount,
          rows: [
            _SettingsRow(
              icon: SaqIcons.logout,
              title: strings.logout,
              chevron: true,
              onTap: () => ref.read(authControllerProvider.notifier).logout(),
            ),
          ],
        ),
        _Section(
          title: strings.sectionPrivacy,
          rows: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Gap.l, vertical: 14),
              child: Text(strings.privacyBody, style: text.small.copyWith(color: c.textSecondary)),
            ),
          ],
        ),
      ],
    );
  }
}

/// A label and a card of rows split by thin lines.
class _Section extends StatelessWidget {
  const _Section({required this.title, required this.rows});

  final String title;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: Gap.screen),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionLabel(title),
          const SizedBox(height: Gap.s),
          SaqCard(
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < rows.length; i++) ...[
                  if (i > 0) const Divider(),
                  rows[i],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.icon,
    required this.title,
    this.subtitle,
    this.below,
    this.chevron = false,
    this.onTap,
    this.tint,
    this.iconColor,
  });

  final IconData icon;
  final String title;
  final String? subtitle;

  /// Under the text, e.g. the status of a protection feature.
  final Widget? below;
  final bool chevron;
  final VoidCallback? onTap;
  final Color? tint;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final c = context.saq;
    final text = Theme.of(context).textTheme;
    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: Gap.l, vertical: Gap.m),
      child: Row(
        crossAxisAlignment: below == null ? CrossAxisAlignment.center : CrossAxisAlignment.start,
        children: [
          IconCircle(icon: icon, background: tint ?? c.brandTint, color: iconColor ?? c.brand, size: 40, iconSize: 22),
          const SizedBox(width: Gap.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                WordSafeText(title, style: text.bodyBold),
                if (subtitle != null) ...[
                  const SizedBox(height: 1),
                  WordSafeText(subtitle!, style: text.small.copyWith(color: c.textSecondary)),
                ],
                if (below != null) ...[const SizedBox(height: Gap.m), below!],
              ],
            ),
          ),
          if (chevron) ...[
            const SizedBox(width: Gap.s),
            Icon(SaqIcons.chevronRight, color: c.textSecondary, size: 24),
          ],
        ],
      ),
    );
    return onTap == null ? row : InkWell(onTap: onTap, child: row);
  }
}

/// On: a green badge, since the feature cannot be switched off from inside
/// the app. Off: a «Включить» button.
class _ProtectionStatus extends StatelessWidget {
  const _ProtectionStatus({required this.on, required this.strings, required this.onTurnOn});

  final bool on;
  final AppStrings strings;
  final Future<void> Function() onTurnOn;

  @override
  Widget build(BuildContext context) {
    final c = context.saq;
    if (!on) {
      return Align(
        alignment: Alignment.centerLeft,
        child: FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(0, kMinTapTarget), padding: const EdgeInsets.symmetric(horizontal: Gap.l)),
          onPressed: onTurnOn,
          child: Text(strings.turnOn),
        ),
      );
    }
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: Gap.m, vertical: 6),
        decoration: BoxDecoration(color: c.safeTint, borderRadius: BorderRadius.circular(99)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(SaqIcons.check, size: 18, color: c.safe),
            const SizedBox(width: Gap.xs),
            Text(strings.enabled, style: Theme.of(context).textTheme.smallBold.copyWith(color: c.safe)),
          ],
        ),
      ),
    );
  }
}

class _PermissionCard extends StatelessWidget {
  const _PermissionCard({required this.strings, required this.onGrant, required this.onOpenSettings});

  final AppStrings strings;
  final Future<void> Function() onGrant;
  final Future<void> Function() onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final c = context.saq;
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(Gap.l),
      decoration: BoxDecoration(color: c.suspiciousTint, borderRadius: BorderRadius.circular(Radii.card)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(SaqIcons.suspicious, color: c.suspicious),
              const SizedBox(width: Gap.s),
              Expanded(child: Text(strings.guardPermissionTitle, style: text.bodyBold)),
            ],
          ),
          const SizedBox(height: Gap.s),
          Text(strings.guardPermissionBody, style: text.small),
          const SizedBox(height: Gap.m),
          Wrap(
            spacing: Gap.s,
            runSpacing: Gap.s,
            children: [
              FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(0, kMinTapTarget)),
                onPressed: onGrant,
                child: Text(strings.guardPermissionGrant),
              ),
              TextButton(onPressed: onOpenSettings, child: Text(strings.guardPermissionSettings)),
            ],
          ),
        ],
      ),
    );
  }
}
