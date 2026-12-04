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

  Map<String, dynamic> toJson() {
    return {
      'gatewayHost': gatewayHost,
      'gatewayPort': gatewayPort,
      'canPort': canPort,
      'signalTag': signalTag,
    };
  }

  factory FavoriteSignalKey.fromJson(Map<String, dynamic> json) {
    final gatewayHost = json['gatewayHost'];
    final gatewayPort = json['gatewayPort'];
    final canPort = json['canPort'];
    final signalTag = json['signalTag'];

    if (gatewayHost is! String ||
        gatewayHost.trim().isEmpty ||
        gatewayPort is! int ||
        gatewayPort < 1 ||
        gatewayPort > 65535 ||
        canPort is! String ||
        canPort.trim().isEmpty ||
        signalTag is! String ||
        signalTag.trim().isEmpty) {
      throw const FormatException('Invalid favorite signal key');
    }

    return FavoriteSignalKey(
      gatewayHost: gatewayHost,
      gatewayPort: gatewayPort,
      canPort: canPort,
      signalTag: signalTag,
    );
  }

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
