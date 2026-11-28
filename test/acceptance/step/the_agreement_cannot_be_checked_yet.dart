import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/world.dart';

/// Usage: the agreement cannot be checked yet
Future<void> theAgreementCannotBeCheckedYet(WidgetTester tester) async {
  expect(tester.widget<CheckboxListTile>(find.byType(CheckboxListTile)).onChanged, isNull);
  expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Registrar conformidad')).onPressed, isNull);
  expect(World.current.buyer.separations.map((separation) => separation.acknowledgedAt), everyElement(isNull));
}
