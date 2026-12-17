class CompanionCredentials {
  const CompanionCredentials({
    required this.host,
    required this.port,
    required this.deviceId,
    required this.accessToken,
    required this.certificateSha256,
  });

  final String host;
  final int port;
  final String deviceId;
  final String accessToken;
  final String certificateSha256;

  Map<String, dynamic> toJson() => {
        'host': host,
        'port': port,
        'deviceId': deviceId,
        'accessToken': accessToken,
        'certificateSha256': certificateSha256,
      };

  factory CompanionCredentials.fromJson(Map<String, dynamic> json) {
    return CompanionCredentials(
      host: json['host'] as String,
      port: json['port'] as int,
      deviceId: json['deviceId'] as String,
      accessToken: json['accessToken'] as String,
      certificateSha256: json['certificateSha256'] as String,
    );
  }
}
