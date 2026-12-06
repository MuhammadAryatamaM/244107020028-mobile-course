import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('lib/ contains no hardcoded private keys or access tokens', () {
    final root = Directory('lib');
    expect(
      root.existsSync(),
      isTrue,
      reason: 'Run this test from the Flutter project root.',
    );

    final patterns = <String, RegExp>{
      'private key': RegExp(r'-----BEGIN (RSA |EC )?PRIVATE KEY-----'),
      'GitHub token': RegExp(r'ghp_[0-9A-Za-z]{20,}'),
      'Slack token': RegExp(r'xox[baprs]-[0-9A-Za-z-]{10,}'),
      'AWS access key': RegExp(r'AKIA[0-9A-Z]{16}'),
      'Google API key': RegExp(r'AIza[0-9A-Za-z_-]{20,}'),
    };

    final violations = <String>[];

    for (final entity in root.listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) {
        continue;
      }

      // Generated Firebase client configuration. These are public client
      // identifiers, not secrets; they are restricted in Google Cloud Console
      // and discussed in docs/security-review.md.
      if (entity.path.endsWith('firebase_options.dart')) {
        continue;
      }

      final content = entity.readAsStringSync();
      patterns.forEach((label, pattern) {
        if (pattern.hasMatch(content)) {
          violations.add('${entity.path}: $label');
        }
      });
    }

    expect(violations, isEmpty, reason: violations.join('\n'));
  });
}
