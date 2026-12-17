import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

import 'models.dart';

class CompanionApi {
  CompanionApi(this.credentials) {
    _client = HttpClient(
      context: SecurityContext(withTrustedRoots: false),
    )
      ..connectionTimeout = const Duration(seconds: 6)
      ..idleTimeout = const Duration(seconds: 20)
      ..badCertificateCallback = (certificate, host, port) {
        final actual = sha256.convert(certificate.der).toString().toLowerCase();
        return actual == credentials.certificateSha256.toLowerCase();
      };
  }

  final CompanionCredentials credentials;
  late final HttpClient _client;

  Future<Map<String, dynamic>> getStatus() async {
    final result = await _request('GET', '/v1/mobile/status', authenticated: true);
    return result;
  }

  Future<Map<String, dynamic>?> getSnapshot() async {
    final result = await _request('GET', '/v1/mobile/snapshot', authenticated: true);
    return result.isEmpty ? null : result;
  }

  Future<void> revokeDevice() async {
    await _request(
      'POST',
      '/v1/mobile/revoke',
      authenticated: true,
      body: const <String, dynamic>{},
    );
  }

  Future<void> reviewPreview(String id, {required bool approve}) async {
    final action = approve ? 'approve' : 'reject';
    await _request(
      'POST',
      '/v1/mobile/approvals/$id/$action',
      authenticated: true,
      body: const <String, dynamic>{},
    );
  }

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    required bool authenticated,
    Map<String, dynamic>? body,
  }) async {
    final uri = Uri(
      scheme: 'https',
      host: credentials.host,
      port: credentials.port,
      path: path,
    );
    final request = await _client.openUrl(method, uri);
    request.headers.set(HttpHeaders.acceptHeader, 'application/json');
    request.headers.set('x-studio-lite-client', 'mobile');
    if (authenticated) {
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer ${credentials.accessToken}');
    }
    if (body != null) {
      request.headers.contentType = ContentType.json;
      request.write(jsonEncode(body));
    }

    final response = await request.close().timeout(const Duration(seconds: 10));
    final text = await response.transform(utf8.decoder).join();
    if (response.statusCode == HttpStatus.noContent) return <String, dynamic>{};
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw HttpException(
        'Companion returned HTTP ${response.statusCode}: ${text.substring(0, text.length.clamp(0, 300).toInt())}',
        uri: uri,
      );
    }
    if (text.isEmpty) return <String, dynamic>{};
    final decoded = jsonDecode(text);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Companion returned an unexpected response.');
    }
    return decoded;
  }

  static Future<CompanionCredentials> pair({
    required String host,
    required int port,
    required String pairingCode,
    required String certificateSha256,
    required String deviceName,
    required String platform,
  }) async {
    final normalizedFingerprint = certificateSha256
        .replaceAll(':', '')
        .replaceAll(' ', '')
        .toLowerCase();
    if (!RegExp(r'^[a-f0-9]{64}$').hasMatch(normalizedFingerprint)) {
      throw const FormatException('Certificate SHA-256 must be 64 hexadecimal characters.');
    }
    if (host.trim().isEmpty || port < 1 || port > 65535) {
      throw const FormatException('Enter a valid desktop IP address and port.');
    }

    final temporary = CompanionCredentials(
      host: host.trim(),
      port: port,
      deviceId: '',
      accessToken: '',
      certificateSha256: normalizedFingerprint,
    );
    final api = CompanionApi(temporary);
    try {
      final result = await api._request(
        'POST',
        '/v1/mobile/pair',
        authenticated: false,
        body: {
          'pairingCode': pairingCode.trim(),
          'deviceName': deviceName,
          'platform': platform,
        },
      );
      final returnedFingerprint = (result['certificateSha256'] as String? ?? '').toLowerCase();
      if (returnedFingerprint != normalizedFingerprint) {
        throw const FormatException('Desktop certificate fingerprint changed during pairing.');
      }
      return CompanionCredentials(
        host: host.trim(),
        port: port,
        deviceId: result['deviceId'] as String,
        accessToken: result['accessToken'] as String,
        certificateSha256: normalizedFingerprint,
      );
    } finally {
      api.close();
    }
  }

  void close() {
    _client.close(force: true);
  }
}
