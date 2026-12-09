class MqttStatus {
  const MqttStatus({
    required this.connected,
    this.connectedSince,
    this.lastError,
  });

  final bool connected;
  final DateTime? connectedSince;
  final String? lastError;

  bool get isEstablished => connected && connectedSince != null;

  factory MqttStatus.fromJson(Map<String, dynamic> json) {
    final connected = json['connected'];

    if (connected is! bool) {
      throw const FormatException('Invalid MQTT status.');
    }

    final since = json['connectedSince'];
    final error = json['lastError'];

    return MqttStatus(
      connected: connected,
      connectedSince: switch (since) {
        int milliseconds => DateTime.fromMillisecondsSinceEpoch(
          milliseconds,
          isUtc: true,
        ),
        String text => DateTime.tryParse(text),
        _ => null,
      },
      lastError: error is String && error.isNotEmpty ? error : null,
    );
  }
}
