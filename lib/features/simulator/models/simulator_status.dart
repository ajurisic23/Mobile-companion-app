class SimulatorStatus {
  const SimulatorStatus({
    required this.enabled,
    required this.running,
    this.scenario,
    this.port,
  });

  final bool enabled;
  final bool running;
  final String? scenario;
  final String? port;

  factory SimulatorStatus.fromJson(Map<String, dynamic> json) {
    final enabled = json['enabled'];
    final running = json['running'];
    if (enabled is! bool || running is! bool) {
      throw const FormatException('Invalid simulator status.');
    }

    final scenario = json['scenario'];
    final port = json['port'];

    return SimulatorStatus(
      enabled: enabled,
      running: running,
      scenario: scenario is String ? scenario : null,
      port: port is String ? port : null,
    );
  }
}