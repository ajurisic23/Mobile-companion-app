const int mqttMinPort = 1;
const int mqttMaxPort = 65535;
const int mqttMinQos = 0;
const int mqttMaxQos = 2;

const String _pemBegin = '-----BEGIN CERTIFICATE-----';
const String _pemEnd = '-----END CERTIFICATE-----';

String? validateMqttBroker(String? value) {
  final text = value?.trim() ?? '';
  if (text.isEmpty) return 'Enter a broker address.';
  if (text.contains(RegExp(r'\s'))) {
    return 'Broker address must not contain spaces.';
  }
  return null;
}

String? validateMqttPort(String? value) {
  final text = value?.trim() ?? '';
  if (text.isEmpty) return 'Enter a port.';
  final port = int.tryParse(text);
  if (port == null) return 'Port must be a whole number.';
  if (port < mqttMinPort || port > mqttMaxPort) {
    return 'Port must be between $mqttMinPort and $mqttMaxPort.';
  }
  return null;
}

String? validateMqttClientId(String? value) {
  final text = value?.trim() ?? '';
  if (text.isEmpty) return 'Enter a client ID.';
  return null;
}

String? validateMqttKeepAlive(String? value) {
  final text = value?.trim() ?? '';
  if (text.isEmpty) return 'Enter keep alive in seconds.';
  final seconds = int.tryParse(text);
  if (seconds == null) return 'Keep alive must be a whole number.';
  if (seconds < 0) return 'Keep alive cannot be negative.';
  return null;
}

String? validateMqttCaCert(String? value) {
  final text = value?.trim() ?? '';
  if (text.isEmpty) return null;
  if (!text.contains(_pemBegin) || !text.contains(_pemEnd)) {
    return 'Enter a valid PEM certificate.';
  }
  return null;
}

int? parseMqttPort(String value) => int.tryParse(value.trim());

int? parseMqttKeepAlive(String value) => int.tryParse(value.trim());
