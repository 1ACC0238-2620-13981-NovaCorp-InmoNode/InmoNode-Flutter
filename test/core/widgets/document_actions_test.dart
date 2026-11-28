import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inmonode/core/widgets/document_actions.dart';

void main() {
  test('opens document links over https, and plain http only on a local development host', () {
    expect(documentUri('https://bucket.s3.amazonaws.com/contract.pdf'), isNotNull);
    expect(documentUri('http://localhost:9000/inmonode/contract.pdf'), isNotNull);
    expect(documentUri('http://10.0.2.2:9000/inmonode/contract.pdf'), isNotNull);
    expect(documentUri('http://files.example.com/contract.pdf'), isNull);
    expect(documentUri('javascript:alert(1)'), isNull);
    expect(documentUri('file:///sdcard/contract.pdf'), isNull);
    expect(documentUri('contract.pdf'), isNull);
  });

  Future<void> pumpAction(WidgetTester tester, Future<bool> Function() action) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AsyncAction(label: 'Guardar', doneMessage: 'Guardado.', action: action),
        ),
      ),
    );
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
  }

  testWidgets('confirms an action that was done', (tester) async {
    await pumpAction(tester, () async => true);

    expect(find.text('Guardado.'), findsOneWidget);
  });

  testWidgets('stays silent when the user closed the dialog of the action', (tester) async {
    await pumpAction(tester, () async => false);

    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('shows why an action failed instead of confirming it', (tester) async {
    await pumpAction(tester, () async => throw const FormatException('El archivo debe tener hasta 5 MB.'));

    expect(find.text('El archivo debe tener hasta 5 MB.'), findsOneWidget);
    expect(find.text('Guardado.'), findsNothing);
  });
}
