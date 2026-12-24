# Redesign screenshots

Screenshots of the redesigned mobile app (light and dark themes) and the web dashboard. Task
SAQ-35. The older pre-redesign screenshots are in [docs/prototype](../docs/prototype/README.md).

**When and from what:** captured on 2026-10-22, between about 18:05 and 18:40 (UTC+5), except
`app-dark/17-scam-sms-notification.png` (about 22:10).

- **Mobile app:** branch `SAQ-40-mobile-redesign` (PR #20) before it was merged. During the
  capture the branch moved from `a995fdd` to `f2df092`. The exact commit was not recorded.
- **Web dashboard:** `main` as of 2026-10-22.

**Setup:** full stack on a MacBook. The mobile app ran on the Android emulator (API 36) with
`API_BASE_URL=http://10.0.2.2:8080`, using the model `baseline-tfidf-logreg-v1`. Only demo
accounts (`+7700000000x`) and invented sender numbers (`+7701555xxxx`) appear. No real user data
is shown.

## Differences from the current version

These screens predate later changes merged into `main`:

- **Onboarding (`app-dark/01`):** the welcome text now says that call speech is recognised only
  in Russian (commit `17fca05`).
- **Web Messages (`web/03`):** the User column now masks phone numbers (SAQ-62). This screenshot
  shows them in full. They are demo accounts only.
- **Web colours (`web/*`):** accents were later matched to the logo (SAQ-58).

## Evidence notes

- **Call screens (`app-dark/10`–`12`):** the screenshots do not show whether the transcript came
  from speech recognition or from the manual demo fragment. Do not use them as evidence of speech
  recognition.
- **Model page (`web/04`):** the `real-only` metrics label refers to the legacy course/seed
  cohort. See the [implementation and evidence record](../docs/implementation-evidence.md).

## Files

| Folder | Screens |
|---|---|
| `app-dark/` | 01–02 onboarding, 03 login, 04–05 home, 06–09 SMS check (Russian and Kazakh), 10–12 call analysis, 13 history, 14–15 settings, 16 inbox scan, 17 scam SMS notification |
| `app-light/` | 01 home, 02–03 SMS check, 04 history, 05 settings |
| `web/` | 01 login, 02 metrics dashboard, 03 flagged messages, 04 model versions |

## Design v2 (SAQ-145)

`app-v2/` shows the mobile app after design v2: palette A «Тёплый дом», built from the iPhone
mockups. Captured on 2026-12-24 from branch `SAQ-145-mobile-redesign-v2`.

- **`NN-*.png`** are rendered by `saqbol-mobile/test/screenshots/design_screenshots_test.dart`, a
  widget test at iPhone 16 size (393 × 852 pt at 2×) with the bundled Nunito and the Material
  icons. They are numbered like the mockups. They show the iPhone variant unless the name says
  `android`; `K03` is Home in Kazakh. The status bar and the home indicator are not drawn. All
  data is demo data, and every phone number is masked as `+7 XXX XXX XX XX`. To regenerate, run
  `flutter test --update-goldens --dart-define=SCREENSHOTS=true test/screenshots` in
  `saqbol-mobile`.
- **`compare/`** puts each mockup (left) next to the app (right), for 01–13.
- **`emulator/`** shows the release APK on the Android emulator (API 36) against the local stack,
  `main` at `8e574af`:
  - Home and a result in the light theme;
  - the dark theme in Kazakh at 320 dp width with text at 130 %.

### Differences from the mockups

- **No name or initials on Home, and no profile in Settings.** The API returns neither the
  user's name nor the phone number, so Home says «Здравствуйте!» and shows the shield instead.
- **Functions the app does not have are left out:**
  - «Забыли пароль?»;
  - «Мои устройства»;
  - «Сменить пароль»;
  - «Размер текста».
- **Coming with open PRs:** the speech-language row and «Удалить аккаунт и данные» in Settings
  come with PR #50 and PR #57. Until then the privacy text is the current one.
- **Onboarding** keeps the sentence that call speech is recognised in Russian only. That is true
  on `main`.
- **Call alert:** what raised concern is listed longest phrase first. That is the app's existing
  rule.
- **Call timer:** counts from the moment the check started.

