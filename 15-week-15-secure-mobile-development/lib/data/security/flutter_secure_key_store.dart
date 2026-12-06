import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../domain/secure_key_store.dart';

/// Keystore-backed secure storage for the Gemini API key.
///
/// The storage key and namespace are intentionally unchanged from the previous
/// direct implementation so keys saved by older builds remain readable.
class FlutterSecureKeyStore implements SecureKeyStore {
  static const String storageKey = 'ai_api_key';

  /// Explicit Android policy. The plugin defaults are already strong, but
  /// stating them here makes the accepted cipher suite reviewable.
  static const AndroidOptions androidOptions = AndroidOptions(
    resetOnError: true,
    migrateOnAlgorithmChange: true,
    keyCipherAlgorithm:
        KeyCipherAlgorithm.RSA_ECB_OAEPwithSHA_256andMGF1Padding,
    storageCipherAlgorithm: StorageCipherAlgorithm.AES_GCM_NoPadding,
  );

  final FlutterSecureStorage _storage;

  FlutterSecureKeyStore({FlutterSecureStorage? storage})
    : _storage =
          storage ?? const FlutterSecureStorage(aOptions: androidOptions);

  @override
  Future<String?> read() => _storage.read(key: storageKey);

  @override
  Future<void> write(String value) =>
      _storage.write(key: storageKey, value: value);

  @override
  Future<void> delete() => _storage.delete(key: storageKey);

  @override
  Future<bool> hasValue() async {
    final value = await read();
    return value != null && value.isNotEmpty;
  }
}
