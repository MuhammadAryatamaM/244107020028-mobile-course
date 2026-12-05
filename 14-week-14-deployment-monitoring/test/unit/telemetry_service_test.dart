import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:week5_offline_notes/data/telemetry/telemetry_service.dart';

void main() {
  group('TelemetryService Unit Tests', () {
    late TelemetryService telemetry;

    setUp(() {
      telemetry = TelemetryService.testInstance();
      telemetry.clearHistory();
    });

    test('initialize sets version and release channel', () async {
      await telemetry.initialize();

      expect(telemetry.isInitialized, isTrue);
      expect(telemetry.customKeys['app_version'], '1.1.0+3');
      expect(telemetry.customKeys['release_channel'], 'internal-beta');
      expect(telemetry.customKeys.containsKey('environment'), isTrue);
    });

    test('sanitizeParameters redacts and hashes sensitive fields', () {
      final raw = <String, Object?>{
        'note_id': 42,
        'has_title': true,
        'body': 'My secret note content containing sensitive information',
        'api_key': 'AIzaSySecretApiKey123',
        'password': 'mySuperSecretPassword',
        'duration_ms': 350,
      };

      final sanitized = telemetry.sanitizeParameters(raw);

      expect(sanitized['note_id'], 42);
      expect(sanitized['has_title'], true);
      expect(sanitized['duration_ms'], 350);

      // Sensitive text parameters must be converted to length or redacted
      expect(sanitized.containsKey('body'), isFalse);
      expect(sanitized['body_length'], 55);
      expect(sanitized.containsKey('api_key'), isFalse);
      expect(sanitized['api_key_length'], 21);
      expect(sanitized['password_length'], 21);
    });

    test('logEvent stores sanitized event record in history', () async {
      await telemetry.logEvent(
        name: 'note_summarized',
        parameters: {
          'duration_ms': 120,
          'success': true,
          'body': 'Private data',
        },
      );

      expect(telemetry.eventsHistory.length, 1);
      final event = telemetry.eventsHistory.first;
      expect(event.name, 'note_summarized');
      expect(event.parameters['duration_ms'], 120);
      expect(event.parameters['success'], true);
      expect(event.parameters['body_length'], 12);
      expect(event.parameters.containsKey('body'), isFalse);
    });

    test(
      'recordError captures non-fatal and fatal errors with custom context',
      () async {
        await telemetry.initialize();
        await telemetry.setCustomKey('device_model', 'Pixel 8');

        // 1. Non-fatal error
        await telemetry.recordError(
          Exception('Network timeout'),
          StackTrace.current,
          reason: 'Sync attempt failed',
          fatal: false,
        );

        // 2. Fatal crash
        await telemetry.recordError(
          StateError('Null pointer crash'),
          StackTrace.current,
          reason: 'Unhandled runtime error',
          fatal: true,
        );

        expect(telemetry.errorsHistory.length, 2);

        final nonFatal = telemetry.errorsHistory[0];
        expect(nonFatal.fatal, isFalse);
        expect(nonFatal.reason, 'Sync attempt failed');
        expect(nonFatal.customKeys['device_model'], 'Pixel 8');

        final fatal = telemetry.errorsHistory[1];
        expect(fatal.fatal, isTrue);
        expect(fatal.reason, 'Unhandled runtime error');
      },
    );

    test('recordFlutterFatalError records details as fatal error', () async {
      final details = FlutterErrorDetails(
        exception: Exception('Widget build failed'),
        stack: StackTrace.current,
        context: ErrorDescription('building NotesAppBar'),
      );

      await telemetry.recordFlutterFatalError(details);

      expect(telemetry.errorsHistory.length, 1);
      final recorded = telemetry.errorsHistory.first;
      expect(recorded.fatal, isTrue);
      expect(recorded.reason, contains('building NotesAppBar'));
    });

    test('setUserId anonymizes email addresses to preserve privacy', () async {
      await telemetry.setUserId('john.doe@example.com');
      expect(telemetry.userId, startsWith('anon_'));
      expect(telemetry.userId, isNot(contains('@')));

      await telemetry.setUserId('user_valid_id_123');
      expect(telemetry.userId, 'user_valid_id_123');
    });

    test(
      'simulateNonFatalError records test exception without crashing',
      () async {
        await telemetry.simulateNonFatalError();

        expect(telemetry.errorsHistory.length, 1);
        expect(telemetry.errorsHistory.first.fatal, isFalse);
        expect(
          telemetry.errorsHistory.first.reason,
          'Manual telemetry verification test',
        );
      },
    );
  });
}
