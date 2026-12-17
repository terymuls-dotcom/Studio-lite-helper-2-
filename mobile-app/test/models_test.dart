import 'package:flutter_test/flutter_test.dart';
import 'package:studio_lite_mobile/src/models.dart';

void main() {
  group('CompanionCredentials', () {
    test('serializes and restores pinned companion identity', () {
      final fingerprint = List<String>.filled(64, 'a').join();
      final original = CompanionCredentials(
        host: '192.168.1.50',
        port: 43822,
        deviceId: 'device-123',
        accessToken: 'session-token',
        certificateSha256: fingerprint,
      );

      final restored = CompanionCredentials.fromJson(original.toJson());

      expect(restored.host, original.host);
      expect(restored.port, original.port);
      expect(restored.deviceId, original.deviceId);
      expect(restored.accessToken, original.accessToken);
      expect(restored.certificateSha256, original.certificateSha256);
    });
  });
}
