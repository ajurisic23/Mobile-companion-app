class FavoriteSignalKey {
  const FavoriteSignalKey({
    required this.gatewayHost,
    required this.gatewayPort,
    required this.canPort,
    required this.signalTag,
  });

  final String gatewayHost;
  final int gatewayPort;
  final String canPort;
  final String signalTag;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FavoriteSignalKey &&
          other.gatewayHost == gatewayHost &&
          other.gatewayPort == gatewayPort &&
          other.canPort == canPort &&
          other.signalTag == signalTag;

  @override
  int get hashCode => Object.hash(gatewayHost, gatewayPort, canPort, signalTag);
}
