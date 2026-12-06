/// Abstraction over OS-backed secure storage for small secrets.
///
/// Implementations must use the Android Keystore / iOS Keychain. Never store
/// tokens or API keys in SharedPreferences, plain files, or logs.
abstract interface class SecureKeyStore {
  Future<String?> read();

  Future<void> write(String value);

  Future<void> delete();

  Future<bool> hasValue();
}
