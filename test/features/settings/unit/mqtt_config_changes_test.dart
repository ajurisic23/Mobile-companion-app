import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_companion_app/features/settings/models/mqtt_config.dart';
import 'package:mobile_companion_app/features/settings/models/mqtt_config_update.dart';
import 'package:mobile_companion_app/features/settings/utils/mqtt_config_changes.dart';

const _current = MqttConfig(
  broker: 'broker.local',
  port: 1883,
  clientId: 'canapp',
  username: 'user',
  passwordSet: true,
  tls: MqttTlsConfig(enabled: false, insecureSkipVerify: false),
  keepAliveSeconds: 30,
  qos: 1,
  retain: false,
  cleanSession: true,
  lastWill: MqttLastWill(
    topic: 'canapp/status',
    payload: 'offline',
    qos: 1,
    retain: true,
  ),
);

const _noUsername = MqttConfig(
  broker: 'broker.local',
  port: 1883,
  clientId: 'canapp',
  passwordSet: true,
  tls: MqttTlsConfig(enabled: false, insecureSkipVerify: false),
  keepAliveSeconds: 30,
  qos: 1,
  retain: false,
  cleanSession: true,
);

const _noPassword = MqttConfig(
  broker: 'broker.local',
  port: 1883,
  clientId: 'canapp',
  username: 'user',
  passwordSet: false,
  tls: MqttTlsConfig(enabled: false, insecureSkipVerify: false),
  keepAliveSeconds: 30,
  qos: 1,
  retain: false,
  cleanSession: true,
);

const _withCert = MqttConfig(
  broker: 'broker.local',
  port: 8883,
  clientId: 'canapp',
  username: 'user',
  passwordSet: true,
  tls: MqttTlsConfig(enabled: true, insecureSkipVerify: false, caCert: 'old'),
  keepAliveSeconds: 30,
  qos: 1,
  retain: false,
  cleanSession: true,
);

MqttConfigUpdate _build({
  MqttConfig current = _current,
  String? broker,
  int? port,
  String? clientId,
  String? username,
  String password = '',
  bool clearPassword = false,
  bool? tlsEnabled,
  bool? insecureSkipVerify,
  String? caCert,
  int? keepAliveSeconds,
  int? qos,
  bool? retain,
  bool? cleanSession,
}) {
  return buildMqttConfigUpdate(
    current: current,
    broker: broker ?? current.broker,
    port: port ?? current.port,
    clientId: clientId ?? current.clientId,
    username: username ?? current.username ?? '',
    password: password,
    clearPassword: clearPassword,
    tlsEnabled: tlsEnabled ?? current.tls.enabled,
    insecureSkipVerify: insecureSkipVerify ?? current.tls.insecureSkipVerify,
    caCert: caCert ?? current.tls.caCert ?? '',
    keepAliveSeconds: keepAliveSeconds ?? current.keepAliveSeconds,
    qos: qos ?? current.qos,
    retain: retain ?? current.retain,
    cleanSession: cleanSession ?? current.cleanSession,
  );
}

void main() {
  group('buildMqttConfigUpdate', () {
    test('returns an empty update when nothing changed', () {
      expect(_build().isEmpty, isTrue);
    });

    test('ignores surrounding whitespace', () {
      final update = _build(
        broker: '  broker.local ',
        clientId: ' canapp ',
        username: ' user ',
      );

      expect(update.isEmpty, isTrue);
    });

    test('trims the broker when it changes', () {
      final update = _build(broker: '  new.local  ');

      expect(update.broker, 'new.local');
    });

    test('sends all fields when something changed', () {
      final update = _build(qos: 2);

      expect(update.broker, 'broker.local');
      expect(update.port, 1883);
      expect(update.clientId, 'canapp');
      expect(update.username, 'user');
      expect(update.tls?.enabled, isFalse);
      expect(update.keepAliveSeconds, 30);
      expect(update.qos, 2);
      expect(update.retain, isFalse);
      expect(update.cleanSession, isTrue);
      expect(update.password, isNull);
      expect(update.clearPassword, isFalse);
    });

    test('detects a port change', () {
      final update = _build(port: 8883);

      expect(update.isEmpty, isFalse);
      expect(update.port, 8883);
    });

    test('detects a client ID change', () {
      final update = _build(clientId: 'other');

      expect(update.isEmpty, isFalse);
      expect(update.clientId, 'other');
    });

    test('detects a username change', () {
      final update = _build(username: 'admin');

      expect(update.isEmpty, isFalse);
      expect(update.username, 'admin');
    });

    test('detects a cleared username', () {
      final update = _build(username: '');

      expect(update.isEmpty, isFalse);
      expect(update.username, '');
    });

    test('treats a missing username and an empty field as the same', () {
      expect(_build(current: _noUsername).isEmpty, isTrue);
    });

    test('sends a typed password', () {
      final update = _build(password: 'new');

      expect(update.isEmpty, isFalse);
      expect(update.password, 'new');
      expect(update.clearPassword, isFalse);
    });

    test('clears the password when it is set', () {
      final update = _build(clearPassword: true);

      expect(update.isEmpty, isFalse);
      expect(update.clearPassword, isTrue);
      expect(update.password, isNull);
    });

    test('does not clear a password that is not set', () {
      expect(_build(current: _noPassword, clearPassword: true).isEmpty, isTrue);
    });

    test('prefers a typed password over clearing', () {
      final update = _build(password: 'new', clearPassword: true);

      expect(update.password, 'new');
      expect(update.clearPassword, isFalse);
    });

    test('detects TLS being enabled', () {
      final update = _build(tlsEnabled: true);

      expect(update.isEmpty, isFalse);
      expect(update.tls?.enabled, isTrue);
    });

    test('ignores the certificate check option while TLS is off', () {
      expect(_build(insecureSkipVerify: true).isEmpty, isTrue);
    });

    test('keeps the certificate check option while TLS is on', () {
      final update = _build(tlsEnabled: true, insecureSkipVerify: true);

      expect(update.tls?.enabled, isTrue);
      expect(update.tls?.insecureSkipVerify, isTrue);
    });

    test('detects a certificate change and trims it', () {
      final update = _build(caCert: '  cert  ');

      expect(update.isEmpty, isFalse);
      expect(update.tls?.caCert, 'cert');
    });

    test('sends no certificate when the field is emptied', () {
      final update = _build(current: _withCert, caCert: '');

      expect(update.isEmpty, isFalse);
      expect(update.tls?.caCert, isNull);
    });

    test('detects a keep alive change', () {
      final update = _build(keepAliveSeconds: 60);

      expect(update.isEmpty, isFalse);
      expect(update.keepAliveSeconds, 60);
    });

    test('detects a retain change', () {
      final update = _build(retain: true);

      expect(update.isEmpty, isFalse);
      expect(update.retain, isTrue);
    });

    test('detects a clean session change', () {
      final update = _build(cleanSession: false);

      expect(update.isEmpty, isFalse);
      expect(update.cleanSession, isFalse);
    });

    test('passes the existing last will through unchanged', () {
      final update = _build(qos: 2);

      expect(update.lastWill, same(_current.lastWill));
    });

    test('sends no last will when there is none', () {
      final update = _build(current: _noUsername, qos: 2);

      expect(update.lastWill, isNull);
    });
  });
}
