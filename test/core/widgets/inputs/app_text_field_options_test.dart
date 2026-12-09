import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_companion_app/core/widgets/inputs/app_text_field.dart';

Future<TextEditingController> _pump(
  WidgetTester tester, {
  bool obscureText = false,
  int? minLines,
  int? maxLines = 1,
  String? helperText,
  Widget? suffixIcon,
  List<TextInputFormatter>? inputFormatters,
  ValueChanged<String>? onChanged,
}) async {
  final controller = TextEditingController();
  addTearDown(controller.dispose);

  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: AppTextField(
          controller: controller,
          label: 'Field',
          obscureText: obscureText,
          minLines: minLines,
          maxLines: maxLines,
          helperText: helperText,
          suffixIcon: suffixIcon,
          inputFormatters: inputFormatters,
          onChanged: onChanged,
        ),
      ),
    ),
  );

  return controller;
}

void main() {
  testWidgets('shows the text by default', (tester) async {
    await _pump(tester);

    final field = tester.widget<EditableText>(find.byType(EditableText));

    expect(field.obscureText, isFalse);
    expect(field.maxLines, 1);
  });

  testWidgets('hides the text when obscureText is set', (tester) async {
    await _pump(tester, obscureText: true);

    final field = tester.widget<EditableText>(find.byType(EditableText));

    expect(field.obscureText, isTrue);
  });

  testWidgets('shows the helper text', (tester) async {
    await _pump(tester, helperText: 'Password is set');

    expect(find.text('Password is set'), findsOneWidget);
  });

  testWidgets('shows the suffix icon', (tester) async {
    await _pump(tester, suffixIcon: const Icon(Icons.visibility));

    expect(find.byIcon(Icons.visibility), findsOneWidget);
  });

  testWidgets('reports changes while typing', (tester) async {
    String? changed;
    await _pump(tester, onChanged: (value) => changed = value);

    await tester.enterText(find.byType(TextFormField), 'abc');

    expect(changed, 'abc');
  });

  testWidgets('applies the input formatters', (tester) async {
    final controller = await _pump(
      tester,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
    );

    await tester.enterText(find.byType(TextFormField), 'a1b2c3');

    expect(controller.text, '123');
  });

  testWidgets('supports multiple lines', (tester) async {
    await _pump(tester, minLines: 2, maxLines: 3);

    final field = tester.widget<EditableText>(find.byType(EditableText));

    expect(field.minLines, 2);
    expect(field.maxLines, 3);
  });
}
