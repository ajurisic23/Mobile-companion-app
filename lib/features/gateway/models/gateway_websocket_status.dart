import 'dart:convert';

class GatewayStatusMessage {
  const GatewayStatusMessage({
    required this.type,
    required this.timestamp,
    required this.status,
    required this.version,
    required this.ports,
    required this.transmitter,
    required this.mqtt,
    required this.gnss,
  });

  final String type;
  final int timestamp;
  final String status;
  final String version;
  final Map<String, GatewayPortStatus> ports;
  final GatewayTransmitterStatus transmitter;
  final GatewayMqttStatus mqtt;
  final GatewayGnssStatus gnss;

  bool get isOk => status.toLowerCase() == 'ok';

  factory GatewayStatusMessage.fromJson(Map<String, dynamic> json) {
    final parsedPorts = <String, GatewayPortStatus>{};
    final rawPorts = json['ports'];

    if (rawPorts is Map<String, dynamic>) {
      for (final entry in rawPorts.entries) {
        if (entry.value is Map<String, dynamic>) {
          parsedPorts[entry.key] = GatewayPortStatus.fromJson(
            entry.value as Map<String, dynamic>,
          );
        }
      }
    }

    return GatewayStatusMessage(
      type: (json['type'] as String?) ?? 'status',
      timestamp: (json['timestamp'] as num?)?.toInt() ?? 0,
      status: (json['status'] as String?) ?? 'unknown',
      version: (json['version'] as String?) ?? '',
      ports: parsedPorts,
      transmitter: GatewayTransmitterStatus.fromJson(_mapOrEmpty(json['transmitter'])),
      mqtt: GatewayMqttStatus.fromJson(_mapOrEmpty(json['mqtt'])),
      gnss: GatewayGnssStatus.fromJson(_mapOrEmpty(json['gnss'])),
    );
  }

  static GatewayStatusMessage? tryFromRawMessage(String rawMessage) {
    try {
      final cleaned = rawMessage.trim().replaceFirst(RegExp(r'^<\s*'), '');
      final decoded = jsonDecode(cleaned);
      if (decoded is Map<String, dynamic>) {
        return GatewayStatusMessage.fromJson(decoded);
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}

class GatewayPortStatus {
  const GatewayPortStatus({
    required this.reader,
    required this.buffer,
  });

  final GatewayReaderStatus reader;
  final GatewayBufferStatus buffer;

  factory GatewayPortStatus.fromJson(Map<String, dynamic> json) {
    return GatewayPortStatus(
      reader: GatewayReaderStatus.fromJson(_mapOrEmpty(json['reader'])),
      buffer: GatewayBufferStatus.fromJson(_mapOrEmpty(json['buffer'])),
    );
  }
}

class GatewayReaderStatus {
  const GatewayReaderStatus({
    required this.running,
    required this.totalReceived,
    required this.ratePerSecond,
    required this.baudRate,
  });

  final bool running;
  final int totalReceived;
  final num ratePerSecond;
  final int baudRate;

  factory GatewayReaderStatus.fromJson(Map<String, dynamic> json) {
    return GatewayReaderStatus(
      running: (json['running'] as bool?) ?? false,
      totalReceived: (json['totalReceived'] as num?)?.toInt() ?? 0,
      ratePerSecond: (json['ratePerSecond'] as num?) ?? 0,
      baudRate: (json['baudRate'] as num?)?.toInt() ?? 0,
    );
  }
}

class GatewayBufferStatus {
  const GatewayBufferStatus({
    required this.count,
    required this.capacity,
    required this.utilization,
    required this.state,
  });

  final int count;
  final int capacity;
  final num utilization;
  final String state;

  factory GatewayBufferStatus.fromJson(Map<String, dynamic> json) {
    return GatewayBufferStatus(
      count: (json['count'] as num?)?.toInt() ?? 0,
      capacity: (json['capacity'] as num?)?.toInt() ?? 0,
      utilization: (json['utilization'] as num?) ?? 0,
      state: (json['state'] as String?) ?? 'unknown',
    );
  }
}

class GatewayTransmitterStatus {
  const GatewayTransmitterStatus({
    required this.enabled,
    required this.running,
    required this.published,
    required this.dropped,
  });

  final bool enabled;
  final bool running;
  final int published;
  final int dropped;

  factory GatewayTransmitterStatus.fromJson(Map<String, dynamic> json) {
    return GatewayTransmitterStatus(
      enabled: (json['enabled'] as bool?) ?? false,
      running: (json['running'] as bool?) ?? false,
      published: (json['published'] as num?)?.toInt() ?? 0,
      dropped: (json['dropped'] as num?)?.toInt() ?? 0,
    );
  }
}

class GatewayMqttStatus {
  const GatewayMqttStatus({
    required this.enabled,
    required this.connected,
  });

  final bool enabled;
  final bool connected;

  factory GatewayMqttStatus.fromJson(Map<String, dynamic> json) {
    return GatewayMqttStatus(
      enabled: (json['enabled'] as bool?) ?? false,
      connected: (json['connected'] as bool?) ?? false,
    );
  }
}

class GatewayGnssStatus {
  const GatewayGnssStatus({
    required this.running,
    required this.enabled,
    required this.valid,
  });

  final bool running;
  final bool enabled;
  final bool valid;

  factory GatewayGnssStatus.fromJson(Map<String, dynamic> json) {
    return GatewayGnssStatus(
      running: (json['running'] as bool?) ?? false,
      enabled: (json['enabled'] as bool?) ?? false,
      valid: (json['valid'] as bool?) ?? false,
    );
  }
}

Map<String, dynamic> _mapOrEmpty(Object? value) {
  if (value is Map<String, dynamic>) return value;
  return const <String, dynamic>{};
}