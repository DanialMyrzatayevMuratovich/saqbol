import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Remembers the chosen theme (`system`, `light` or `dark`) between launches.
class ThemeStorage {
  ThemeStorage(this._storage);

  final FlutterSecureStorage _storage;

  static const _key = 'app_theme';

  Future<String?> read() => _storage.read(key: _key);

  Future<void> save(String mode) => _storage.write(key: _key, value: mode);
}

/// Remembers that the user turned on automatic SMS checks, so the listener is
/// started again after the app restarts.
class GuardPrefs {
  GuardPrefs(this._storage);

  final FlutterSecureStorage _storage;

  static const _key = 'sms_guard_on';

  Future<bool> isSmsGuardOn() async => await _storage.read(key: _key) == '1';

  Future<void> setSmsGuardOn() => _storage.write(key: _key, value: '1');
}

/// Remembers the consent given at the end of onboarding (NFR-13): which version
/// of the consent text the user agreed to on this phone, and for which account
/// and version the server already holds the record.
class ConsentStorage {
  ConsentStorage(this._storage);

  final FlutterSecureStorage _storage;

  static const _agreedKey = 'consent_version';
  static const _recordedKey = 'consent_recorded';

  /// The version of the consent text the user agreed to; null before that.
  Future<String?> agreedVersion() => _storage.read(key: _agreedKey);

  Future<void> agree(String version) => _storage.write(key: _agreedKey, value: version);

  /// The account and version of the last consent the server recorded.
  Future<String?> recorded() => _storage.read(key: _recordedKey);

  Future<void> markRecorded(String accountAndVersion) => _storage.write(key: _recordedKey, value: accountAndVersion);

  /// Forgets the consent, so the next account agrees again before anything is
  /// sent. Used when the account is deleted.
  Future<void> clear() async {
    await _storage.delete(key: _agreedKey);
    await _storage.delete(key: _recordedKey);
  }
}
