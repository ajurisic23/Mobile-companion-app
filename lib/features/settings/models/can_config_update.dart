class CanConfigUpdate {
  const CanConfigUpdate({
    this.enabled,
    this.termination,
    this.baudRate,
    this.activeProfile,
    this.discoveryMode,
  });

  final bool? enabled;
  final bool? termination;
  final int? baudRate;
  final String? activeProfile;
  final bool? discoveryMode;

  bool get isEmpty =>
      enabled == null &&
          termination == null &&
          baudRate == null &&
          activeProfile == null &&
          discoveryMode == null;

  Map<String, Object> toJson() {
    return {
      'enabled': ?enabled,
      'termination': ?termination,
      'baudRate': ?baudRate,
      'activeProfile': ?activeProfile,
      'discoveryMode': ?discoveryMode,
    };
  }
}