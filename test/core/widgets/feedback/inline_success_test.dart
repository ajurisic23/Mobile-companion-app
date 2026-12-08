import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_companion_app/core/widgets/feedback/inline_success.dart';

Future<void> _pump(WidgetTester tester, Widget child) {
  return tester.pumpWidget(
    MaterialApp(
      home: Scaffold(body: Center(child: child)),
    ),
  );
}

void main() {
  testWidgets('shows the message', (tester) async {
    await _pump(tester, const InlineSuccess(message: 'Saved.'));

    expect(find.text('Saved.'), findsOneWidget);
  });

  testWidgets('shows every detail', (tester) async {
    await _pump(
      tester,
      const InlineSuccess(message: 'Saved.', details: ['First', 'Second']),
    );

    expect(find.text('First'), findsOneWidget);
    expect(find.text('Second'), findsOneWidget);
  });

  testWidgets('shows only the message when there are no details', (
    tester,
  ) async {
    await _pump(tester, const InlineSuccess(message: 'Saved.'));

    expect(find.byType(Text), findsOneWidget);
  });

  testWidgets('shows a success icon', (tester) async {
    await _pump(tester, const InlineSuccess(message: 'Saved.'));

    expect(find.byIcon(Icons.check_circle_outline), findsOneWidget);
  });

  testWidgets('is announced to assistive technology', (tester) async {
    await _pump(tester, const InlineSuccess(message: 'Saved.'));

    final liveRegions = find.byWidgetPredicate(
      (widget) => widget is Semantics && widget.properties.liveRegion == true,
    );

    expect(liveRegions, findsOneWidget);
  });

  testWidgets('fills the available width', (tester) async {
    await _pump(
      tester,
      const SizedBox(width: 300, child: InlineSuccess(message: 'Saved.')),
    );

    expect(tester.getSize(find.byType(InlineSuccess)).width, 300);
  });
}
