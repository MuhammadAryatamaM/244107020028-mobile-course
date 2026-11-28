import 'package:flutter/foundation.dart';

/// Interface for crash monitoring and telemetry event logging.
abstract class TelemetryServiceInterface {
  /// Initializes the telemetry service with environment/build metadata.
  Future<void> initialize();

  /// Records an uncaught error or handled exception.
  Future<void> recordError(
    dynamic exception,
    StackTrace? stack, {
    String? reason,
    bool fatal = false,
  });

  /// Handles fatal Flutter framework errors.
  Future<void> recordFlutterFatalError(FlutterErrorDetails details);

  /// Logs a non-sensitive analytics event.
  Future<void> logEvent({
    required String name,
    Map<String, Object?>? parameters,
  });

  /// Sets custom diagnostic key-value pairs for error context.
  Future<void> setCustomKey(String key, Object value);

  /// Sets an anonymous user identifier. Never use PII (email, phone, etc.).
  Future<void> setUserId(String? userId);

  /// Sanitizes parameter map to strip PII and sensitive content.
  Map<String, Object?> sanitizeParameters(Map<String, Object?>? rawParams);
}
