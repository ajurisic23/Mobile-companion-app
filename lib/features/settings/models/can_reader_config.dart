class CanReaderConfig {
  const CanReaderConfig({
    this.enabled,
    this.termination,
    this.transceiverPower,
    this.baudRate,
    this.activeProfile,
    this.discoveryMode,
    this.sideEffects = const [],
  });

  factory CanReaderConfig.fromJson(Object? json) {
    if (json is! Map) {
      throw const FormatException(
        'CAN reader configuration must be an object.',
      );
    }

    final sideEffects = json['sideEffects'];

    return CanReaderConfig(
      enabled: _read<bool>(json['enabled']),
      termination: _read<bool>(json['termination']),
      transceiverPower: _read<bool>(json['transceiverPower']),
      baudRate: _read<int>(json['baudRate']),
      activeProfile: _read<String>(json['activeProfile']),
      discoveryMode: _read<bool>(json['discoveryMode']),
      sideEffects: sideEffects is List
          ? sideEffects.whereType<String>().toList()
          : const [],
    );
  }

  final bool? enabled;
  final bool? termination;
  final bool? transceiverPower;
  final int? baudRate;
  final String? activeProfile;
  final bool? discoveryMode;
  final List<String> sideEffects;

  String? get baudRateLabel {
    final rate = baudRate;
    if (rate == null) {
      return null;
    }
    if (rate % 1000 == 0) {
      return '${rate ~/ 1000} kbit/s';
    }
    return '$rate bit/s';
  }

  static T? _read<T>(Object? value) => value is T ? value : null;
}