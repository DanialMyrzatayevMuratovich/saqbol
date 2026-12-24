import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../core/strings.dart';
import '../../shared/app_theme.dart';
import '../../shared/brand.dart';
import '../../shared/locale_switcher.dart';
import '../../shared/platform.dart';
import '../../shared/saq_icons.dart';
import '../../shared/saq_widgets.dart';
import 'auth_controller.dart';

/// The phone field shows a fixed «+7» and takes the rest of the number. A
/// pasted or autofilled full number (+7…, 7…, 8…) is accepted too.
String fullPhone(String local) {
  var digits = local.replaceAll(RegExp(r'\D'), '');
  if (digits.isEmpty) return '';
  if (digits.length == 11 && (digits.startsWith('7') || digits.startsWith('8'))) digits = digits.substring(1);
  return '+7$digits';
}

/// What goes after «+7» for a stored full number.
String localPhone(String phone) {
  if (phone.startsWith('+7')) return phone.substring(2);
  if (phone.length == 11 && phone.startsWith('8')) return phone.substring(1);
  return phone;
}

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  bool _registerMode = false;
  bool _remember = false;
  bool _showPassword = false;
  // Credentials of the in-flight submit, saved or cleared once it succeeds.
  String? _pendingPhone;
  String? _pendingPassword;

  @override
  void initState() {
    super.initState();
    _loadSaved();
  }

  Future<void> _loadSaved() async {
    final saved = await ref.read(credentialsStorageProvider).read();
    if (saved == null || !mounted) return;
    setState(() {
      _phoneController.text = localPhone(saved.phone);
      _passwordController.text = saved.password;
      _remember = true;
    });
  }

  Future<void> _persistCredentials() async {
    final storage = ref.read(credentialsStorageProvider);
    if (_remember && _pendingPhone != null && _pendingPassword != null) {
      await storage.save(_pendingPhone!, _pendingPassword!);
    } else {
      await storage.clear();
    }
  }

  /// Unticking deletes the saved phone and password at once. Waiting for the
  /// next successful login would bring them back if the app is closed or the
  /// login fails. Ticking saves nothing until a login succeeds.
  void _setRemember(bool value) {
    setState(() => _remember = value);
    if (!value) ref.read(credentialsStorageProvider).clear();
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  void _submit() {
    final phone = fullPhone(_phoneController.text);
    final password = _passwordController.text;
    if (phone.isEmpty || password.isEmpty) return;
    _pendingPhone = phone;
    _pendingPassword = password;

    final controller = ref.read(authControllerProvider.notifier);
    if (_registerMode) {
      controller.register(phone, password, _nameController.text.trim());
    } else {
      controller.login(phone, password);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(authControllerProvider);
    final strings = ref.watch(stringsProvider);
    final c = context.saq;
    final text = Theme.of(context).textTheme;

    ref.listen<AuthState>(authControllerProvider, (previous, next) {
      if (previous?.status != AuthStatus.authenticated && next.status == AuthStatus.authenticated && _pendingPhone != null) {
        _persistCredentials();
      }
    });

    Widget labelled(String label, Widget field) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(label, style: text.smallBold.copyWith(color: c.textSecondary)),
            const SizedBox(height: 6),
            field,
          ],
        );

    return Scaffold(
      body: SafeArea(
        child: AutofillGroup(
          child: ScrollWithBottom(
            items: [
              const Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: Gap.m,
                runSpacing: Gap.m,
                children: [SaqWordmark(), LocaleSwitcher()],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(_registerMode ? strings.createAccount : strings.loginTitle, style: text.title),
                  ),
                  const SizedBox(height: Gap.xs),
                  Text(strings.tagline, style: text.body.copyWith(color: c.textSecondary)),
                ],
              ),
              if (_registerMode)
                labelled(
                  strings.name,
                  TextField(
                    key: const Key('name'),
                    controller: _nameController,
                    textCapitalization: TextCapitalization.words,
                    autofillHints: const [AutofillHints.name],
                    style: text.body,
                  ),
                ),
              labelled(
                strings.phone,
                TextField(
                  key: const Key('phone'),
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  autofillHints: const [AutofillHints.telephoneNumber],
                  style: text.body,
                  decoration: InputDecoration(
                    hintText: 'XXX XXX XX XX',
                    prefixIcon: Padding(
                      padding: const EdgeInsets.only(left: Gap.l, right: 10),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('+7', style: text.bodyBold),
                          const SizedBox(width: Gap.m),
                          Container(width: 1, height: 24, color: c.borderCard),
                        ],
                      ),
                    ),
                    prefixIconConstraints: const BoxConstraints(minHeight: kMinTapTarget),
                  ),
                ),
              ),
              labelled(
                strings.password,
                TextField(
                  key: const Key('password'),
                  controller: _passwordController,
                  obscureText: !_showPassword,
                  autofillHints: const [AutofillHints.password],
                  onSubmitted: (_) => _submit(),
                  style: text.body,
                  decoration: InputDecoration(
                    suffixIcon: IconButton(
                      tooltip: _showPassword ? strings.hidePassword : strings.showPassword,
                      icon: Icon(_showPassword ? SaqIcons.eyeOff : SaqIcons.eye, color: c.textSecondary),
                      onPressed: () => setState(() => _showPassword = !_showPassword),
                    ),
                  ),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SaqCheckbox(value: _remember, onChanged: _setRemember, label: strings.rememberMe),
                  if (isIPhone) ...[
                    const SizedBox(height: Gap.xs),
                    Text(strings.passwordsHint, style: text.small.copyWith(color: c.textSecondary)),
                  ],
                ],
              ),
              if (state.error != null)
                Container(
                  padding: const EdgeInsets.all(Gap.m),
                  decoration: BoxDecoration(color: c.scamTint, borderRadius: BorderRadius.circular(Radii.field)),
                  child: Row(
                    children: [
                      Icon(SaqIcons.scam, color: c.scam),
                      const SizedBox(width: Gap.s),
                      Expanded(child: Text(state.error!, style: text.small)),
                    ],
                  ),
                ),
            ],
            bottom: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SaqButton(
                  label: _registerMode ? strings.register : strings.login,
                  loading: state.submitting,
                  onPressed: _submit,
                ),
                const SizedBox(height: Gap.m),
                SaqButton(
                  kind: SaqButtonKind.outline,
                  height: kButtonHeight,
                  radius: Radii.card,
                  label: _registerMode ? strings.haveAccount : strings.createAccount,
                  onPressed: () => setState(() => _registerMode = !_registerMode),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
