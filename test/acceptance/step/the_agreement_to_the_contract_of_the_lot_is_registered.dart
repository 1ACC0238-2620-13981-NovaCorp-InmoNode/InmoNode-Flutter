import 'package:flutter_test/flutter_test.dart';
import 'package:inmonode/features/separations/presentation/contract_reading_page.dart';

import '../support/in_memory_buyer_services.dart';
import '../support/world.dart';

/// Usage: the agreement to the contract of the lot {'N-01'} is registered
Future<void> theAgreementToTheContractOfTheLotIsRegistered(WidgetTester tester, String code) async {
  final world = World.current;
  final separation = world.buyer.separationOf(code);
  expect(separation.acknowledgedAt, isNotNull);
  // The pages came from the signed link of that contract, asked again when the buyer opened it.
  expect(world.drawnContracts, [InMemoryBuyerServices.contractUrl(separation.contractId!)]);
  expect(find.byType(ContractReadingPage), findsNothing);
  expect(find.text('Conformidad registrada.'), findsOneWidget);
}
