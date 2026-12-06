import 'dart:developer' as developer;

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

import '../../domain/telemetry_service_interface.dart';

/// Representation of a recorded telemetry analytics event.
class TelemetryEventRecord {
  final DateTime timestamp;
  final String name;
  final Map<String, Object?> parameters;

  const TelemetryEventRecord({
    required this.timestamp,
    required this.name,
    required this.parameters,
  });

  @override
  String toString() =>
      'TelemetryEventRecord(name: $name, time: $timestamp, params: $parameters)';
}

/// Representation of a recorded crash or error report.
class TelemetryErrorRecord {
  final DateTime timestamp;
  final dynamic error;
  final StackTrace? stackTrace;
  final String? reason;
  final bool fatal;
  final Map<String, Object> customKeys;

  const TelemetryErrorRecord({
    required this.timestamp,
    required this.error,
    this.stackTrace,
    this.reason,
    required this.fatal,
    required this.customKeys,
  });

  @override
  String toString() =>
      'TelemetryErrorRecord(error: $error, reason: $reason, fatal: $fatal, keys: $customKeys)';
}

/// Implementation of Telemetry and Crash Monitoring service.
/// Provides error recording (fatal/non-fatal) and privacy-first event tracking.
class TelemetryService implements TelemetryServiceInterface {
  static TelemetryService? _instance;

  static TelemetryService get instance {
    _instance ??= TelemetryService._internal();
    return _instance!;
  }

  TelemetryService._internal();

  /// Visible for testing to provide isolated instances.
  factory TelemetryService.testInstance() => TelemetryService._internal();

  final Map<String, Object> _customKeys = {};
  final List<TelemetryEventRecord> _eventsHistory = [];
  final List<TelemetryErrorRecord> _errorsHistory = [];
  String? _userId;
  bool _isInitialized = false;
  bool _firebaseReady = false;

  bool get isInitialized => _isInitialized;

  /// True when Firebase Crashlytics/Analytics initialized successfully on a
  /// supported platform (Android/iOS). Always false in tests and on desktop.
  bool get isFirebaseEnabled => _firebaseReady;

  static bool get _supportsFirebase {
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
  }

  List<TelemetryEventRecord> get eventsHistory =>
      List.unmodifiable(_eventsHistory);
  List<TelemetryErrorRecord> get errorsHistory =>
      List.unmodifiable(_errorsHistory);
  Map<String, Object> get customKeys => Map.unmodifiable(_customKeys);
  String? get userId => _userId;

  static const Set<String> _sensitivePatterns = {
    'body',
    'content',
    'password',
    'token',
    'secret',
    'apikey',
    'api_key',
    'credential',
    'auth',
    'email',
    'phone',
    'prompt',
  };

  static final RegExp _googleKeyHeaderPattern = RegExp(
    r'(x-goog-api-key\s*[:=]\s*)\S+',
    caseSensitive: false,
  );
  static final RegExp _googleApiKeyPattern = RegExp(r'AIza[0-9A-Za-z_-]{20,}');
  static final RegExp _bearerTokenPattern = RegExp(
    r'Bearer\s+[A-Za-z0-9._~+/\-=]+',
    caseSensitive: false,
  );
  static final RegExp _emailPattern = RegExp(
    r'[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}',
  );
  static final RegExp _phonePattern = RegExp(
    r'(?<!\d)(?:\+62|62|0)8[1-9][0-9]{6,11}(?!\d)',
  );

  /// Removes high-signal secrets and identifiers from text before logging.
  ///
  /// Crash reports keep the original exception for Crashlytics, but device
  /// logs must never contain API keys, bearer tokens, emails, or phone numbers.
  static String redactSensitiveText(String input) {
    return input
        .replaceAllMapped(
          _googleKeyHeaderPattern,
          (match) => '${match.group(1)}[REDACTED]',
        )
        .replaceAll(_googleApiKeyPattern, '[REDACTED_API_KEY]')
        .replaceAllMapped(_bearerTokenPattern, (match) => 'Bearer [REDACTED]')
        .replaceAll(_emailPattern, '[REDACTED_EMAIL]')
        .replaceAll(_phonePattern, '[REDACTED_PHONE]');
  }

  static void _debugLog(String message, {StackTrace? stackTrace}) {
    if (kDebugMode) {
      developer.log(message, name: 'TelemetryService', stackTrace: stackTrace);
    }
  }

  static bool _isKeySensitive(String key) {
    final lowerKey = key.toLowerCase();
    if (lowerKey == 'id' || lowerKey.endsWith('_id')) {
      return false;
    }
    return _sensitivePatterns.any((pattern) => lowerKey.contains(pattern));
  }

  @override
  Future<void> initialize() async {
    _isInitialized = true;
    _customKeys['app_version'] = '1.1.0+3';
    _customKeys['release_channel'] = 'internal-beta';
    _customKeys['environment'] = kReleaseMode ? 'production' : 'debug';

    _debugLog('TelemetryService initialized with keys: $_customKeys');
  }

  /// Initializes Firebase and enables Crashlytics + Analytics forwarding.
  ///
  /// Safe to call on every platform: on web/desktop, in unit tests, or when
  /// Firebase is not yet configured (no google-services.json), it simply
  /// leaves the local telemetry working and returns false.
  Future<bool> initializeFirebase() async {
    if (!_supportsFirebase) {
      _debugLog('Firebase telemetry skipped on this platform.');
      return false;
    }

    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(true);
      await FirebaseAnalytics.instance.setAnalyticsCollectionEnabled(true);
      _firebaseReady = true;
      _debugLog('Firebase Crashlytics & Analytics enabled.');
    } catch (error, stack) {
      _firebaseReady = false;
      _debugLog(
        'Firebase initialization failed; continuing with local telemetry only: '
        '${redactSensitiveText(error.toString())}',
        stackTrace: stack,
      );
    }
    return _firebaseReady;
  }

  @override
  Future<void> recordError(
    dynamic exception,
    StackTrace? stack, {
    String? reason,
    bool fatal = false,
  }) async {
    final record = TelemetryErrorRecord(
      timestamp: DateTime.now(),
      error: exception,
      stackTrace: stack,
      reason: reason,
      fatal: fatal,
      customKeys: Map<String, Object>.from(_customKeys),
    );

    _errorsHistory.add(record);

    _debugLog(
      '${fatal ? "[FATAL CRASH]" : "[NON-FATAL ERROR]"} '
      '${redactSensitiveText(exception.toString())} '
      '(Reason: ${redactSensitiveText(reason ?? 'No reason')})',
      stackTrace: stack,
    );

    if (_firebaseReady) {
      try {
        await FirebaseCrashlytics.instance.recordError(
          exception,
          stack,
          reason: reason,
          fatal: fatal,
        );
      } catch (_) {
        // Telemetry must never break app logic.
      }
    }
  }

  @override
  Future<void> recordFlutterFatalError(FlutterErrorDetails details) async {
    await recordError(
      details.exception,
      details.stack,
      reason:
          details.context?.toDescription() ?? 'Flutter framework fatal error',
      fatal: true,
    );
  }

  @override
  Future<void> logEvent({
    required String name,
    Map<String, Object?>? parameters,
  }) async {
    final sanitized = sanitizeParameters(parameters);
    final record = TelemetryEventRecord(
      timestamp: DateTime.now(),
      name: name,
      parameters: sanitized,
    );

    _eventsHistory.add(record);

    _debugLog(
      'Event logged: $name -> ${redactSensitiveText(sanitized.toString())}',
    );

    if (_firebaseReady) {
      try {
        final analyticsParams = <String, Object>{};
        sanitized.forEach((key, value) {
          if (value is String || value is num || value is bool) {
            analyticsParams[key] = value as Object;
          }
        });
        await FirebaseAnalytics.instance.logEvent(
          name: name,
          parameters: analyticsParams.isEmpty ? null : analyticsParams,
        );
      } catch (_) {
        // Telemetry must never break app logic.
      }
    }
  }

  @override
  Future<void> setCustomKey(String key, Object value) async {
    _customKeys[key] = value;

    if (_firebaseReady) {
      try {
        await FirebaseCrashlytics.instance.setCustomKey(
          key,
          value is String || value is num || value is bool
              ? value
              : value.toString(),
        );
      } catch (_) {
        // Telemetry must never break app logic.
      }
    }
  }

  @override
  Future<void> setUserId(String? userId) async {
    // Ensure we do not accept sensitive raw email or phone numbers as userId
    if (userId != null && (userId.contains('@') || userId.length > 64)) {
      _userId = 'anon_${userId.hashCode.abs()}';
    } else {
      _userId = userId;
    }

    if (_firebaseReady) {
      try {
        await FirebaseCrashlytics.instance.setUserIdentifier(_userId ?? '');
        await FirebaseAnalytics.instance.setUserId(id: _userId);
      } catch (_) {
        // Telemetry must never break app logic.
      }
    }
  }

  @override
  Map<String, Object?> sanitizeParameters(Map<String, Object?>? rawParams) {
    if (rawParams == null) return {};

    final sanitized = <String, Object?>{};

    rawParams.forEach((key, value) {
      final isSensitive = _isKeySensitive(key);

      if (isSensitive) {
        // Redact or convert to non-sensitive length metric
        if (value is String) {
          sanitized['${key}_length'] = value.length;
        } else {
          sanitized[key] = '[REDACTED]';
        }
      } else {
        if (value is num || value is bool || value is String) {
          sanitized[key] = value;
        } else if (value == null) {
          sanitized[key] = null;
        } else {
          sanitized[key] = value.toString();
        }
      }
    });

    return sanitized;
  }

  /// Triggers a simulated non-fatal error for telemetry & triage verification.
  Future<void> simulateNonFatalError() async {
    try {
      throw StateError(
        'Simulated non-fatal test error for telemetry validation',
      );
    } catch (e, stack) {
      await recordError(e, stack, reason: 'Manual telemetry verification test');
    }
  }

  /// Triggers a simulated fatal crash for crash triage verification.
  void simulateCrash() {
    throw Exception(
      'Simulated fatal crash for beta release candidate monitoring',
    );
  }

  /// Clears internal event and error history (useful for test resets).
  void clearHistory() {
    _eventsHistory.clear();
    _errorsHistory.clear();
    _customKeys.clear();
  }
}
