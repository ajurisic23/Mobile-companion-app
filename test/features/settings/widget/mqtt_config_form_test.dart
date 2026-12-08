import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_companion_app/core/widgets/buttons/primary_button.dart';
import 'package:mobile_companion_app/core/widgets/buttons/secondary_button.dart';
import 'package:mobile_companion_app/features/settings/models/mqtt_config.dart';
import 'package:mobile_companion_app/features/settings/models/mqtt_config_update.dart';
import 'package:mobile_companion_app/features/settings/widgets/mqtt_config_form.dart';

MqttConfig _config({bool passwordSet = false, bool tlsEnabled = false}) {
  return MqttConfig(
    broker: 'broker.local',
    port: 1883,
    clientId: 'gateway-1',
    username: 'user',
    passwordSet: passwordSet,
    tls: MqttTlsConfig(enabled: tlsEnabled, insecureSkipVerify: false),
    keepAliveSeconds: 60,
    qos: 1,
    retain: false,
    cleanSession: true,
  );
}

Future<void> _pump(
  WidgetTester tester, {
  MqttConfig? config,
  bool isSaving = false,
  String? errorMessage,
  ValueChanged<MqttConfigUpdate>? onSave,
  VoidCallback? onCancel,
}) {
  tester.view.physicalSize = const Size(800, 3000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  return tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: MqttConfigForm(
            config: config ?? _config(),
            isSaving: isSaving,
            errorMessage: errorMessage,
            onSave: onSave ?? (_) {},
            onCancel: onCancel ?? () {},
          ),
        ),
      ),
    ),
  );
}

Finder _field(String label) => find.widgetWithText(TextFormField, label);
Finder _switch(String label) => find.widgetWithText(SwitchListTile, label);

VoidCallback? _saveAction(WidgetTester tester) {
  return tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed;
}

Future<void> _enter(WidgetTester tester, String label, String text) async {
  await tester.enterText(_field(label), text);
  await tester.pump();
}

Future<void> _save(WidgetTester tester) async {
  await tester.tap(find.text('Save MQTT settings'));
  await tester.pump();
}

void main() {
  testWidgets('shows the current values of the configuration', (tester) async {
    await _pump(tester);

    expect(find.text('broker.local'), findsOneWidget);
    expect(find.text('1883'), findsOneWidget);
    expect(find.text('gateway-1'), findsOneWidget);
    expect(find.text('user'), findsOneWidget);
    expect(find.text('60'), findsOneWidget);
    expect(
      tester.widget<SwitchListTile>(_switch('Clean session')).value,
      isTrue,
    );
    expect(
      tester.widget<SwitchListTile>(_switch('Retain messages')).value,
      isFalse,
    );
  });

  testWidgets('keeps Save disabled while nothing is changed', (tester) async {
    await _pump(tester);

    expect(_saveAction(tester), isNull);
  });

  testWidgets('sends the change when a value is edited', (tester) async {
    MqttConfigUpdate? sent;
    await _pump(tester, onSave: (update) => sent = update);

    await _enter(tester, 'Port', '8883');
    await _save(tester);

    expect(sent?.toJson()['port'], 8883);
    expect(sent?.toJson()['broker'], 'broker.local');
  });

  testWidgets('sends a changed QoS', (tester) async {
    MqttConfigUpdate? sent;
    await _pump(tester, onSave: (update) => sent = update);

    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2 – Exactly once').last);
    await tester.pumpAndSettle();
    await _save(tester);

    expect(sent?.toJson()['qos'], 2);
  });

  group('validation', () {
    testWidgets('does not send an empty broker and shows why', (tester) async {
      var sent = false;
      await _pump(tester, onSave: (_) => sent = true);

      await _enter(tester, 'Broker host', '');
      await _save(tester);

      expect(sent, isFalse);
      expect(find.text('Enter a broker address.'), findsOneWidget);
    });

    testWidgets('does not send a port outside the allowed range', (
      tester,
    ) async {
      var sent = false;
      await _pump(tester, onSave: (_) => sent = true);

      await _enter(tester, 'Port', '70000');
      await _save(tester);

      expect(sent, isFalse);
      expect(find.text('Port must be between 1 and 65535.'), findsOneWidget);
    });

    testWidgets('shows an empty keep alive and keeps Save disabled', (
      tester,
    ) async {
      await _pump(tester);

      await _enter(tester, 'Keep alive (seconds)', '');

      expect(find.text('Enter keep alive in seconds.'), findsOneWidget);
      expect(_saveAction(tester), isNull);
    });

    testWidgets('accepts only digits in the port field', (tester) async {
      await _pump(tester);

      await _enter(tester, 'Port', 'a1b2');

      expect(find.text('12'), findsOneWidget);
    });

    testWidgets('does not send an invalid CA certificate', (tester) async {
      var sent = false;
      await _pump(tester, onSave: (_) => sent = true);

      await tester.tap(_switch('Use TLS'));
      await tester.pump();
      await _enter(tester, 'CA certificate (PEM)', 'not a certificate');
      await _save(tester);

      expect(sent, isFalse);
      expect(find.text('Enter a valid PEM certificate.'), findsOneWidget);
    });
  });

  group('password', () {
    testWidgets('never shows the stored password and explains how it works', (
      tester,
    ) async {
      await _pump(tester, config: _config(passwordSet: true));

      final field = tester.widget<TextFormField>(_field('Password'));

      expect(field.controller?.text, isEmpty);
      expect(
        find.text('A password is set. Leave empty to keep it.'),
        findsOneWidget,
      );
    });

    testWidgets('does not send the password when it is left empty', (
      tester,
    ) async {
      MqttConfigUpdate? sent;
      await _pump(
        tester,
        config: _config(passwordSet: true),
        onSave: (update) => sent = update,
      );

      await _enter(tester, 'Port', '8883');
      await _save(tester);

      expect(sent?.toJson().containsKey('password'), isFalse);
    });

    testWidgets('sends a newly typed password', (tester) async {
      MqttConfigUpdate? sent;
      await _pump(tester, onSave: (update) => sent = update);

      await _enter(tester, 'Password', 'secret');
      await _save(tester);

      expect(sent?.toJson()['password'], 'secret');
    });

    testWidgets('clears the password when removal is chosen', (tester) async {
      MqttConfigUpdate? sent;
      await _pump(
        tester,
        config: _config(passwordSet: true),
        onSave: (update) => sent = update,
      );

      await tester.tap(find.text('Remove the saved password'));
      await tester.pump();
      await _save(tester);

      expect(sent?.toJson().containsKey('password'), isTrue);
      expect(sent?.toJson()['password'], isNull);
      expect(tester.widget<TextFormField>(_field('Password')).enabled, isFalse);
    });

    testWidgets('offers removal only when a password is set', (tester) async {
      await _pump(tester);

      expect(find.text('Remove the saved password'), findsNothing);
    });
  });

  group('TLS', () {
    testWidgets('hides the certificate options while TLS is off', (
      tester,
    ) async {
      await _pump(tester);

      expect(find.text('Skip certificate check'), findsNothing);
      expect(_field('CA certificate (PEM)'), findsNothing);
    });

    testWidgets('shows the certificate options when TLS is on', (tester) async {
      await _pump(tester);

      await tester.tap(_switch('Use TLS'));
      await tester.pump();

      expect(find.text('Skip certificate check'), findsOneWidget);
      expect(_field('CA certificate (PEM)'), findsOneWidget);
    });
  });

  testWidgets('disables the form while saving', (tester) async {
    await _pump(tester, isSaving: true);

    expect(find.text('Saving...'), findsOneWidget);
    expect(_saveAction(tester), isNull);
    expect(
      tester.widget<SecondaryButton>(find.byType(SecondaryButton)).onPressed,
      isNull,
    );
    expect(
      tester.widget<TextFormField>(_field('Broker host')).enabled,
      isFalse,
    );
    expect(tester.widget<SwitchListTile>(_switch('Use TLS')).onChanged, isNull);
  });

  testWidgets('shows the error message from the gateway', (tester) async {
    await _pump(
      tester,
      errorMessage: 'The gateway rejected the settings: port out of range',
    );

    expect(
      find.text('The gateway rejected the settings: port out of range'),
      findsOneWidget,
    );
  });

  testWidgets('calls onCancel when Cancel is tapped', (tester) async {
    var cancelled = false;
    await _pump(tester, onCancel: () => cancelled = true);

    await tester.tap(find.text('Cancel'));
    await tester.pump();

    expect(cancelled, isTrue);
  });
}
