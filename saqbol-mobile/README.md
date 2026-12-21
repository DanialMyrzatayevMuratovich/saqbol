# saqbol_mobile

Flutter app for SaqBol — SMS scam checking with explainable verdicts (KZ/RU).
Stack: Flutter, Riverpod (state), Dio (HTTP), flutter_secure_storage (JWT).

## Run

The backend base URL is injected at build/run time (no hardcoded host):

```bash
# iOS simulator / macOS / web -> host localhost
flutter run --dart-define=API_BASE_URL=http://localhost:8080

# Android emulator -> host is reachable at 10.0.2.2
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080
```

Requires saqbol-backend running (and saqbol-ml behind it).

## iOS (simulator and iPhone)

Needs a Mac with Xcode and CocoaPods. `flutter run` and `flutter build ios` install the pods
themselves (`ios/Podfile`; iOS 13 is the minimum because `speech_to_text` needs it).

```bash
# Simulator: it shares the Mac's localhost
open -a Simulator
flutter run --dart-define=API_BASE_URL=http://localhost:8080

# iPhone: once, open ios/Runner.xcworkspace in Xcode and choose a team under
# Runner -> Signing & Capabilities (a free Apple ID installs for 7 days); on the
# phone turn on Settings -> Privacy & Security -> Developer Mode. Then:
flutter devices
flutter run -d <iphone-id> --release --dart-define=API_BASE_URL=http://<LAN_OR_SERVER_IP>:8080
```

- **Plain HTTP needs no ATS exception.** App Transport Security governs Apple's URL Loading
  System (`URLSession`, web views). SaqBol reaches the backend through `dio` and
  `web_socket_channel`, which use Dart's own sockets, and Flutter's iOS engine allows plain
  HTTP on them (`may_insecurely_connect_to_all_domains = true` in `FlutterDartProject.mm`,
  see flutter/flutter#72723). `Info.plist` therefore has no `NSAppTransportSecurity` key.
  If traffic ever goes through `URLSession` or a web view, use HTTPS; for development,
  `NSAllowsLocalNetworking` allows LAN IPs and `.local` names, and on iOS 17+ an
  `NSExceptionDomains` entry can name a single server IP. Do not add `NSAllowsArbitraryLoads`.
- **Local network prompt.** A backend on a LAN IP (`192.168.x.x`) makes iOS ask once whether
  SaqBol may connect to devices on the local network (`NSLocalNetworkUsageDescription`). The
  first request can fail while the prompt is open: tap Allow and repeat it. A public server IP
  and the simulator do not ask.
- **What works on iOS:** SMS check by pasting the text, history, and live call analysis on
  speaker through Apple speech recognition (the languages depend on iOS). Automatic SMS checks,
  the inbox scan and call screening are Android only: iOS gives apps no access to SMS or
  incoming calls, so Home, Settings and onboarding say so instead of offering to turn them on.
- **Permission texts** are in English in `ios/Runner/Info.plist` and translated in
  `ios/Runner/{en,ru,kk}.lproj/InfoPlist.strings`; iOS shows them in the phone's language.
- **CI:** `.github/workflows/ios.yml` builds for the simulator without signing on every pull
  request that touches `saqbol-mobile/`.

## Structure

```
lib/src/
  core/            app config, token storage, Dio + auth-refresh interceptor, providers
  features/
    auth/          login/register, AuthController (Riverpod Notifier)
    sms/           SMS check screen, VerdictCard, HighlightedMessage (trigger highlighting)
    history/       check history from GET /history
    home/          bottom navigation shell
  shared/          verdict styles (color/label per verdict, category labels)
```

## What it does (this stage)

- Register / login, tokens stored securely; Dio auto-refreshes on 401.
- Manual SMS check (`POST /sms/check`): paste/forward a message, optional sender.
- Verdict card: color-coded verdict, scam probability, category, advice, and the
  original text with trigger phrases highlighted (explainability, FR-3).
- History screen (`GET /history`).

## Next

- Android auto-read of incoming SMS via platform channel (Telephony) — Android only.
- iOS `ILMessageFilterExtension` for unknown senders.
- KZ/RU UI localization toggle (FR-18).
- Voice module (WebSocket `/ws/call`) — later roadmap stage.
