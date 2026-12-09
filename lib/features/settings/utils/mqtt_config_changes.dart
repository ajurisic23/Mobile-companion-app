import 'package:mobile_companion_app/features/settings/models/mqtt_config.dart';
import 'package:mobile_companion_app/features/settings/models/mqtt_config_update.dart';

MqttConfigUpdate buildMqttConfigUpdate({
  required MqttConfig current,
  required String broker,
  required int port,
  required String clientId,
  required String username,
  required String password,
  required bool clearPassword,
  required bool tlsEnabled,
  required bool insecureSkipVerify,
  required String caCert,
  required int keepAliveSeconds,
  required int qos,
  required bool retain,
  required bool cleanSession,
}) {
  final newBroker = broker.trim();
  final newClientId = clientId.trim();
  final newUsername = username.trim();
  final newCaCert = caCert.trim();
  final newInsecure = tlsEnabled && insecureSkipVerify;
  final passwordChanged = password.isNotEmpty;
  final passwordCleared =
      !passwordChanged && clearPassword && current.passwordSet;

  final changed =
      newBroker != current.broker ||
      port != current.port ||
      newClientId != current.clientId ||
      newUsername != (current.username ?? '') ||
      passwordChanged ||
      passwordCleared ||
      tlsEnabled != current.tls.enabled ||
      newInsecure != current.tls.insecureSkipVerify ||
      newCaCert != (current.tls.caCert ?? '') ||
      keepAliveSeconds != current.keepAliveSeconds ||
      qos != current.qos ||
      retain != current.retain ||
      cleanSession != current.cleanSession;

  if (!changed) return const MqttConfigUpdate();

  return MqttConfigUpdate(
    broker: newBroker,
    port: port,
    clientId: newClientId,
    username: newUsername,
    password: passwordChanged ? password : null,
    clearPassword: passwordCleared,
    tls: MqttTlsConfig(
      enabled: tlsEnabled,
      insecureSkipVerify: newInsecure,
      caCert: newCaCert.isEmpty ? null : newCaCert,
    ),
    keepAliveSeconds: keepAliveSeconds,
    qos: qos,
    retain: retain,
    cleanSession: cleanSession,
    lastWill: current.lastWill,
  );
}
