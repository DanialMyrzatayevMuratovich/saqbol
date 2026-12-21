import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../core/strings.dart';
import '../account/consent_recorder.dart';

/// True once the user has agreed, on the onboarding's last page, to the
/// current version of the consent text to send message text to the server
/// for checking. A newer consent text shows the onboarding again.
class OnboardingController extends AsyncNotifier<bool> {
  @override
  Future<bool> build() async =>
      await ref.read(consentStorageProvider).agreedVersion() == AppStrings.consentTextVersion;

  Future<void> finish() async {
    await ref.read(consentStorageProvider).agree(AppStrings.consentTextVersion);
    state = const AsyncData(true);
    // Agreeing to a newer text while logged in: record it now, not at the
    // next start.
    unawaited(ref.read(consentRecorderProvider).record());
  }
}

final onboardingControllerProvider =
    AsyncNotifierProvider<OnboardingController, bool>(OnboardingController.new);
