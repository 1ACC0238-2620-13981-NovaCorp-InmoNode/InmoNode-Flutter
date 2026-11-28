import 'package:flutter_test/flutter_test.dart';

import '../support/world.dart';

/// Usage: the buyer data are registered as the DNI {'45678912'}, the name {'Ana Quispe'} and the phone {'987654321'}
Future<void> theBuyerDataAreRegisteredAsTheDniTheNameAndThePhone(
  WidgetTester tester,
  String document,
  String name,
  String phone,
) async {
  final world = World.current;
  final profile = world.buyer.profile!;
  expect(profile['documentType'], 'DNI');
  expect(profile['documentNumber'], document);
  expect(profile['fullName'], name);
  expect(profile['phone'], phone);
  final photo = profile['identityDocument'] as Map<String, dynamic>;
  expect(photo['contentType'], 'image/png');
  expect(world.buyer.files['/buyer-profiles/${photo['documentId']}']!.bodyBytes.length, photo['sizeBytes']);
}
