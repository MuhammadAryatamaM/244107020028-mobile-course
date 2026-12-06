import 'package:flutter_test/flutter_test.dart';
import 'package:week5_offline_notes/data/ai/gemini_ai_service.dart';
import 'package:week5_offline_notes/domain/secure_key_store.dart';

class _FakeSecureKeyStore implements SecureKeyStore {
  String? _value;

  @override
  Future<void> delete() async {
    _value = null;
  }

  @override
  Future<bool> hasValue() async => _value != null && _value!.isNotEmpty;

  @override
  Future<String?> read() async => _value;

  @override
  Future<void> write(String value) async {
    _value = value;
  }
}

void main() {
  group('SecureKeyStore contract', () {
    test('write then read returns the stored value', () async {
      final store = _FakeSecureKeyStore();

      await store.write('AIza-test-value');

      expect(await store.read(), 'AIza-test-value');
      expect(await store.hasValue(), isTrue);
    });

    test('delete removes the stored value', () async {
      final store = _FakeSecureKeyStore();
      await store.write('AIza-test-value');

      await store.delete();

      expect(await store.read(), isNull);
      expect(await store.hasValue(), isFalse);
    });

    test('hasValue is false for an empty value', () async {
      final store = _FakeSecureKeyStore();

      await store.write('');

      expect(await store.hasValue(), isFalse);
    });
  });

  group('GeminiAiService secure key handling', () {
    test('saves a trimmed key through the secure store', () async {
      final store = _FakeSecureKeyStore();
      final service = GeminiAiService(keyStore: store);

      await service.saveApiKey('  AIza-test-value  ');

      expect(await store.read(), 'AIza-test-value');
      expect(await service.getApiKey(), 'AIza-test-value');
    });

    test('saving an empty key clears the stored key', () async {
      final store = _FakeSecureKeyStore();
      final service = GeminiAiService(keyStore: store);
      await service.saveApiKey('AIza-test-value');

      await service.saveApiKey('   ');

      expect(await store.read(), isNull);
      expect(await store.hasValue(), isFalse);
    });

    test('summarizeNote fails before networking when no key exists', () async {
      final service = GeminiAiService(keyStore: _FakeSecureKeyStore());

      await expectLater(
        service.summarizeNote(title: 'Title', body: 'Body'),
        throwsA(
          isA<Exception>().having(
            (e) => e.toString(),
            'message',
            contains('API Key belum diatur'),
          ),
        ),
      );
    });
  });
}
