import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Android hardening configuration', () {
    late String manifest;

    setUpAll(() {
      manifest = File('android/app/src/main/AndroidManifest.xml')
          .readAsStringSync();
    });

    test('disables backup and data extraction', () {
      expect(manifest, contains('android:allowBackup="false"'));
      expect(manifest, contains('android:fullBackupContent="false"'));
      expect(
        manifest,
        contains('android:dataExtractionRules="@xml/data_extraction_rules"'),
      );
    });

    test('rejects cleartext traffic and trusts only system CAs', () {
      expect(manifest, contains('android:usesCleartextTraffic="false"'));
      expect(
        manifest,
        contains(
          'android:networkSecurityConfig="@xml/network_security_config"',
        ),
      );

      final config = File(
        'android/app/src/main/res/xml/network_security_config.xml',
      ).readAsStringSync();
      expect(config, contains('cleartextTrafficPermitted="false"'));
      expect(config, contains('<certificates src="system" />'));
    });

    test('removes advertising ID permissions from the merged manifest', () {
      expect(manifest, contains('com.google.android.gms.permission.AD_ID'));
      expect(manifest, contains('ACCESS_ADSERVICES_AD_ID'));
      expect(manifest, contains('ACCESS_ADSERVICES_ATTRIBUTION'));
      expect(manifest, contains('tools:node="remove"'));
    });

    test('disables advertising ID and SSAID analytics collection', () {
      expect(manifest, contains('google_analytics_adid_collection_enabled'));
      expect(manifest, contains('google_analytics_ssaid_collection_enabled'));
    });
  });
}
