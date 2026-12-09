class MqttTlsConfig {
  const MqttTlsConfig({
    required this.enabled,
    required this.insecureSkipVerify,
    this.caCert,
  });

  final bool enabled;
  final bool insecureSkipVerify;
  final String? caCert;

  factory MqttTlsConfig.fromJson(Map<String, dynamic> json) {
    return MqttTlsConfig(
      enabled: _readBool(json, 'enabled'),
      insecureSkipVerify: _readBool(json, 'insecureSkipVerify'),
      caCert: _readOptionalString(json, 'caCert'),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'enabled': enabled,
      'insecureSkipVerify': insecureSkipVerify,
      'caCert': ?caCert,
    };
  }
}

class MqttLastWill {
  const MqttLastWill({
    required this.topic,
    required this.payload,
    required this.qos,
    required this.retain,
  });

  final String topic;
  final String payload;
  final int qos;
  final bool retain;

  factory MqttLastWill.fromJson(Map<String, dynamic> json) {
    return MqttLastWill(
      topic: _readString(json, 'topic'),
      payload: _readString(json, 'payload'),
      qos: _readInt(json, 'qos'),
      retain: _readBool(json, 'retain'),
    );
  }

  Map<String, dynamic> toJson() {
    return {'topic': topic, 'payload': payload, 'qos': qos, 'retain': retain};
  }
}

class MqttConfig {
  const MqttConfig({
    required this.broker,
    required this.port,
    required this.clientId,
    required this.passwordSet,
    required this.tls,
    required this.keepAliveSeconds,
    required this.qos,
    required this.retain,
    required this.cleanSession,
    this.username,
    this.lastWill,
    this.sideEffects = const [],
  });

  final String broker;
  final int port;
  final String clientId;
  final String? username;
  final bool passwordSet;
  final MqttTlsConfig tls;
  final int keepAliveSeconds;
  final int qos;
  final bool retain;
  final bool cleanSession;
  final MqttLastWill? lastWill;
  final List<String> sideEffects;

  factory MqttConfig.fromJson(Map<String, dynamic> json) {
    final tls = json['tls'];
    final lastWill = json['lastWill'];
    final sideEffects = json['sideEffects'];

    return MqttConfig(
      broker: _readString(json, 'broker'),
      port: _readInt(json, 'port'),
      clientId: _readString(json, 'clientId'),
      username: _readOptionalString(json, 'username'),
      passwordSet: _readBool(json, 'passwordSet'),
      tls: switch (tls) {
        null => const MqttTlsConfig(enabled: false, insecureSkipVerify: false),
        final Map<String, dynamic> map => MqttTlsConfig.fromJson(map),
        _ => throw const FormatException(
          'Invalid "tls" in MQTT configuration.',
        ),
      },
      keepAliveSeconds: _readInt(json, 'keepAliveSeconds'),
      qos: _readInt(json, 'qos'),
      retain: _readBool(json, 'retain'),
      cleanSession: _readBool(json, 'cleanSession'),
      lastWill: switch (lastWill) {
        null => null,
        final Map<String, dynamic> map => MqttLastWill.fromJson(map),
        _ => throw const FormatException(
          'Invalid "lastWill" in MQTT configuration.',
        ),
      },
      sideEffects: switch (sideEffects) {
        null => const [],
        final List<dynamic> list => list.whereType<String>().toList(),
        _ => throw const FormatException(
          'Invalid "sideEffects" in MQTT configuration.',
        ),
      },
    );
  }
}

String _readString(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is String) return value;
  throw FormatException('Invalid "$key" in MQTT configuration.');
}

String? _readOptionalString(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value == null || value is String) return value as String?;
  throw FormatException('Invalid "$key" in MQTT configuration.');
}

int _readInt(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is int) return value;
  throw FormatException('Invalid "$key" in MQTT configuration.');
}

bool _readBool(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is bool) return value;
  throw FormatException('Invalid "$key" in MQTT configuration.');
}
