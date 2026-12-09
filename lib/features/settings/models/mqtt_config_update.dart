import 'package:mobile_companion_app/features/settings/models/mqtt_config.dart';

class MqttConfigUpdate {
  const MqttConfigUpdate({
    this.broker,
    this.port,
    this.clientId,
    this.username,
    this.password,
    this.clearPassword = false,
    this.tls,
    this.keepAliveSeconds,
    this.qos,
    this.retain,
    this.cleanSession,
    this.lastWill,
  }) : assert(
         !clearPassword || password == null,
         'password and clearPassword cannot be used together',
       );

  final String? broker;
  final int? port;
  final String? clientId;
  final String? username;
  final String? password;
  final bool clearPassword;
  final MqttTlsConfig? tls;
  final int? keepAliveSeconds;
  final int? qos;
  final bool? retain;
  final bool? cleanSession;
  final MqttLastWill? lastWill;

  bool get isEmpty =>
      broker == null &&
      port == null &&
      clientId == null &&
      username == null &&
      password == null &&
      !clearPassword &&
      tls == null &&
      keepAliveSeconds == null &&
      qos == null &&
      retain == null &&
      cleanSession == null &&
      lastWill == null;

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{
      'broker': ?broker,
      'port': ?port,
      'clientId': ?clientId,
      'username': ?username,
      'tls': ?tls?.toJson(),
      'keepAliveSeconds': ?keepAliveSeconds,
      'qos': ?qos,
      'retain': ?retain,
      'cleanSession': ?cleanSession,
      'lastWill': ?lastWill?.toJson(),
    };

    if (clearPassword) {
      json['password'] = null;
    } else if (password != null) {
      json['password'] = password;
    }

    return json;
  }
}
