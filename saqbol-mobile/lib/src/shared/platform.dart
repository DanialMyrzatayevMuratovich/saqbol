import 'package:flutter/foundation.dart';

/// SMS access and call screening exist on Android only. Elsewhere (iPhone)
/// messages are checked on request. Read through `defaultTargetPlatform`, so
/// widget tests can show either variant with `debugDefaultTargetPlatformOverride`.
bool get backgroundGuardAvailable => defaultTargetPlatform == TargetPlatform.android;

/// iPhone-only hints, e.g. the Passwords app on the login screen.
bool get isIPhone => defaultTargetPlatform == TargetPlatform.iOS;
