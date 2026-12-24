import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/strings.dart';
import '../../shared/saq_icons.dart';
import '../../shared/saq_tab_bar.dart';
import '../dashboard/dashboard_screen.dart';
import '../guard/guard_controller.dart';
import '../history/history_providers.dart';
import '../history/history_screen.dart';
import '../settings/settings_screen.dart';
import '../sms/sms_check_screen.dart';
import '../voice/voice_screen.dart';
import 'shell_tab.dart';

/// The main screen: five tabs that keep their state while switching. Each tab
/// draws its own large title, so there is no app bar.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  @override
  void initState() {
    super.initState();
    // Restart the SMS listener the user had turned on and re-read the call
    // screening role, which can be revoked in system settings.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(guardControllerProvider.notifier).restore();
    });
  }

  void _select(ShellTab tab) {
    HapticFeedback.selectionClick();
    if (tab == ShellTab.home || tab == ShellTab.history) {
      ref.invalidate(historyProvider);
      ref.invalidate(historySummaryProvider);
    }
    ref.read(shellTabProvider.notifier).go(tab);
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(stringsProvider);
    final tab = ref.watch(shellTabProvider);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: IndexedStack(
          index: tab.index,
          children: const [
            DashboardScreen(),
            SmsCheckScreen(),
            VoiceScreen(),
            HistoryScreen(),
            SettingsScreen(),
          ],
        ),
      ),
      bottomNavigationBar: SaqTabBar(
        selected: tab.index,
        onSelected: (index) => _select(ShellTab.values[index]),
        tabs: [
          SaqTab(icon: SaqIcons.home, label: strings.tabHome),
          SaqTab(icon: SaqIcons.message, label: strings.tabSms),
          SaqTab(icon: SaqIcons.phone, label: strings.tabCall),
          SaqTab(icon: SaqIcons.history, label: strings.tabHistory),
          SaqTab(icon: SaqIcons.settings, label: strings.tabSettings),
        ],
      ),
    );
  }
}
