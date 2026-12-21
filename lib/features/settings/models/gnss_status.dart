class GnssStatus {
  const GnssStatus({
    required this.enabled,
    required this.available,
    required this.valid,
    this.latitude,
    this.longitude,
    this.altitude,
    this.updatedAt,
    this.sideEffects = const [],
  });

  final bool enabled;
  final bool available;
  final bool valid;
  final double? latitude;
  final double? longitude;
  final double? altitude;
  final DateTime? updatedAt;
  final List<String> sideEffects;

  bool get hasFix => enabled && valid;

  factory GnssStatus.fromJson(Map<String, dynamic> json) {
    return GnssStatus(
      enabled: _requiredBool(json, 'enabled'),
      available: _requiredBool(json, 'available'),
      valid: _requiredBool(json, 'valid'),
      latitude: _optionalDouble(json, 'latitude'),
      longitude: _optionalDouble(json, 'longitude'),
      altitude: _optionalDouble(json, 'altitude'),
      updatedAt: _optionalTime(json, 'updatedAt'),
      sideEffects: _stringList(json['sideEffects']),
    );
  }
}

bool _requiredBool(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is bool) {
    return value;
  }
  throw FormatException('Expected a boolean for "$key".');
}

double? _optionalDouble(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value == null) {
    return null;
  }
  if (value is num) {
    return value.toDouble();
  }
  throw FormatException('Expected a number for "$key".');
}

DateTime? _optionalTime(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value == null) {
    return null;
  }
  if (value is num) {
    return DateTime.fromMillisecondsSinceEpoch(value.toInt());
  }
  throw FormatException('Expected a timestamp for "$key".');
}

List<String> _stringList(Object? value) {
  if (value is List) {
    return value.whereType<String>().toList(growable: false);
  }
  return const [];
}
