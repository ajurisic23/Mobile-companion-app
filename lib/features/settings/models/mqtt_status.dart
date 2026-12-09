class MqttStatus {
  const MqttStatus({required this.connected});

  final bool connected;

  factory MqttStatus.fromJson(Map<String, dynamic> json) {
    final connected = json['connected'];

    if (connected is! bool) {
      throw const FormatException('Invalid MQTT status.');
    }

    return MqttStatus(connected: connected);
  }
}
