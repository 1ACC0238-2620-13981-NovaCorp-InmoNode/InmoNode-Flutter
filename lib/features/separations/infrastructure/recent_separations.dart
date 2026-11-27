import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Navigation references are scoped to the account; the API still checks ownership.
class RecentSeparations {
  final int userId;
  final FlutterSecureStorage storage;
  const RecentSeparations(
    this.userId, {
    this.storage = const FlutterSecureStorage(),
  });
  String get key => 'buyer.$userId.separations';
  Future<List<String>> read() async {
    final value = await storage.read(key: key);
    return value == null ? [] : List<String>.from(jsonDecode(value) as List);
  }

  Future<void> remember(String id) async {
    final previous = await read();
    await storage.write(
      key: key,
      value: jsonEncode({id, ...previous}.toList()),
    );
  }
}
