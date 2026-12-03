import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_companion_app/core/widgets/buttons/primary_button.dart';
import 'package:mobile_companion_app/core/widgets/buttons/secondary_button.dart';
import 'package:mobile_companion_app/features/settings/models/can_config_update.dart';
import 'package:mobile_companion_app/features/settings/models/can_reader_config.dart';
import 'package:mobile_companion_app/features/settings/widgets/can_config_form.dart';
import 'package:mobile_companion_app/features/settings/models/can_profile.dart';

const _config = CanReaderConfig(
  enabled: true,
  termination: true,
  transceiverPower: true,
  baudRate: 250000,
  activeProfile: 'j1939-default',
  discoveryMode: false,
);

Future<void> _pump(
    WidgetTester tester, {
      CanReaderConfig config = _config,
      bool isSaving = false,
      String? errorMessage,
      ValueChanged<CanConfigUpdate>? onSave,
      VoidCallback? onCancel,
      List<CanProfile> profiles = const [],
      bool isLoadingProfiles = false,
      String? profilesError,
      VoidCallback? onRetryProfiles,
    }) {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  return tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: CanConfigForm(
            config: config,
            isSaving: isSaving,
            errorMessage: errorMessage,
            onSave: onSave ?? (_) {},
            onCancel: onCancel ?? () {},
            profiles: profiles,
            isLoadingProfiles: isLoadingProfiles,
            profilesError: profilesError,
            onRetryProfiles: onRetryProfiles,
          ),
        ),
      ),
    ),
  );
}

Finder _switch(String label) => find.widgetWithText(SwitchListTile, label);

VoidCallback? _saveAction(WidgetTester tester) {
  return tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed;
}

void main() {
  testWidgets('shows the current values of the configuration', (tester) async {
    await _pump(tester);

    expect(tester.widget<SwitchListTile>(_switch('Reader enabled')).value,
        isTrue);
    expect(tester.widget<SwitchListTile>(_switch('Termination')).value, isTrue);
    expect(tester.widget<SwitchListTile>(_switch('Discovery mode')).value,
        isFalse);
    expect(find.text('250000'), findsOneWidget);
    expect(find.text('Baud rate (bit/s)'), findsOneWidget);
    expect(find.text('Active profile'), findsOneWidget);
    expect(find.text('j1939-default'), findsOneWidget);
    expect(find.text('Transceiver power'), findsOneWidget);
    expect(find.text('On'), findsOneWidget);
  });

  testWidgets('keeps Save disabled while nothing is changed', (tester) async {
    await _pump(tester);

    expect(_saveAction(tester), isNull);
  });

  testWidgets('sends only the switch that was changed', (tester) async {
    CanConfigUpdate? sent;
    await _pump(tester, onSave: (update) => sent = update);

    await tester.tap(_switch('Discovery mode'));
    await tester.pump();
    await tester.tap(find.text('Save CAN settings'));
    await tester.pump();

    expect(sent?.toJson(), {'discoveryMode': true});
  });

  testWidgets('sends a changed baud rate', (tester) async {
    CanConfigUpdate? sent;
    await _pump(tester, onSave: (update) => sent = update);

    await tester.enterText(find.byType(TextFormField), '500000');
    await tester.pump();
    await tester.tap(find.text('Save CAN settings'));
    await tester.pump();

    expect(sent?.toJson(), {'baudRate': 500000});
  });

  testWidgets('does not send an invalid baud rate and shows why',
          (tester) async {
        var sent = false;
        await _pump(tester, onSave: (_) => sent = true);

        await tester.enterText(find.byType(TextFormField), '5');
        await tester.pump();
        await tester.tap(find.text('Save CAN settings'));
        await tester.pump();

        expect(sent, isFalse);
        expect(
          find.text('Baud rate must be between 10000 and 1000000 bit/s.'),
          findsOneWidget,
        );
      });

  testWidgets('does not send when the baud rate is empty', (tester) async {
    var sent = false;
    await _pump(tester, onSave: (_) => sent = true);

    await tester.tap(_switch('Discovery mode'));
    await tester.pump();
    await tester.enterText(find.byType(TextFormField), '');
    await tester.pump();
    await tester.tap(find.text('Save CAN settings'));
    await tester.pump();

    expect(sent, isFalse);
    expect(find.text('Enter a baud rate.'), findsOneWidget);
  });

  testWidgets('accepts only digits in the baud rate field', (tester) async {
    await _pump(tester);

    await tester.enterText(find.byType(TextFormField), 'abc250');
    await tester.pump();

    expect(find.text('250'), findsOneWidget);
    expect(find.text('abc250'), findsNothing);
  });

  testWidgets('calls onCancel when Cancel is tapped', (tester) async {
    var cancelled = false;
    await _pump(tester, onCancel: () => cancelled = true);

    await tester.tap(find.text('Cancel'));
    await tester.pump();

    expect(cancelled, isTrue);
  });

  testWidgets('disables the form while saving', (tester) async {
    await _pump(tester, isSaving: true);

    expect(find.text('Saving...'), findsOneWidget);
    expect(_saveAction(tester), isNull);
    expect(
      tester.widget<SecondaryButton>(find.byType(SecondaryButton)).onPressed,
      isNull,
    );
    expect(tester.widget<SwitchListTile>(_switch('Termination')).onChanged,
        isNull);
  });

  testWidgets('shows the error message from the gateway', (tester) async {
    await _pump(
      tester,
      errorMessage: 'The gateway returned an error (status 400).',
    );

    expect(
      find.text('The gateway returned an error (status 400).'),
      findsOneWidget,
    );
  });

  group('profile selection', () {
    const profiles = [
      CanProfile(name: 'j1939-default'),
      CanProfile(name: 'j1939-can0.json', readOnly: true),
      CanProfile(name: 'custom.json'),
    ];

    Finder dropdown() => find.byType(DropdownButtonFormField<String>);

    testWidgets('keeps the profile read-only when none are available',
            (tester) async {
          await _pump(tester);

          expect(dropdown(), findsNothing);
          expect(find.text('j1939-default'), findsOneWidget);
        });

    testWidgets('shows a dropdown with the current profile', (tester) async {
      await _pump(tester, profiles: profiles);

      expect(dropdown(), findsOneWidget);
      expect(find.text('Active profile'), findsOneWidget);
      expect(find.text('j1939-default'), findsOneWidget);
    });

    testWidgets('still shows a current profile that is not in the list',
            (tester) async {
          await _pump(
            tester,
            config: const CanReaderConfig(
              enabled: true,
              termination: true,
              baudRate: 250000,
              activeProfile: 'legacy',
              discoveryMode: false,
            ),
            profiles: profiles,
          );

          expect(find.text('legacy'), findsOneWidget);
        });

    testWidgets('sends only the profile when another one is chosen',
            (tester) async {
          CanConfigUpdate? sent;
          await _pump(tester, profiles: profiles, onSave: (update) => sent = update);

          await tester.tap(dropdown());
          await tester.pumpAndSettle();
          await tester.tap(find.text('custom.json').last);
          await tester.pumpAndSettle();
          await tester.tap(find.text('Save CAN settings'));
          await tester.pump();

          expect(sent?.toJson(), {'activeProfile': 'custom.json'});
        });

    testWidgets('keeps Save disabled until another profile is chosen',
            (tester) async {
          await _pump(tester, profiles: profiles);

          expect(_saveAction(tester), isNull);
        });

    testWidgets('disables the dropdown while saving', (tester) async {
      await _pump(tester, profiles: profiles, isSaving: true);

      expect(tester.widget<DropdownButtonFormField<String>>(dropdown()).onChanged,
          isNull);
    });

    testWidgets('shows that profiles are loading', (tester) async {
      await _pump(tester, isLoadingProfiles: true);

      expect(find.text('Loading profiles...'), findsOneWidget);
      expect(dropdown(), findsNothing);
    });

    testWidgets('shows the error and reloads profiles on request',
            (tester) async {
          var reloaded = false;
          await _pump(
            tester,
            profilesError: 'Could not reach the gateway.',
            onRetryProfiles: () => reloaded = true,
          );

          expect(find.text('Could not reach the gateway.'), findsOneWidget);

          await tester.tap(find.text('Reload profiles'));
          await tester.pump();

          expect(reloaded, isTrue);
        });
  });

}