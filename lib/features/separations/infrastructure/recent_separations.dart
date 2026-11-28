import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// A separation requested from this device, kept to reach it before its contract opens an account statement.
class RecentSeparation {
  final String transactionId;
  final String? lotCode;
  final DateTime? requestedAt;

  const RecentSeparation({
    required this.transactionId,
    this.lotCode,
    this.requestedAt,
  });

  Map<String, dynamic> toJson() => {
    'transactionId': transactionId,
    'lotCode': ?lotCode,
    'requestedAt': ?requestedAt?.toUtc().toIso8601String(),
  };

  /// Reads an entry; the first version kept only the transaction id as a string.
  static RecentSeparation? fromJson(Object? value) {
    if (value is String) return RecentSeparation(transactionId: value);
    if (value is Map && value['transactionId'] is String) {
      return RecentSeparation(
        transactionId: value['transactionId'] as String,
        lotCode: value['lotCode'] as String?,
        requestedAt: DateTime.tryParse(value['requestedAt'] as String? ?? ''),
      );
    }
    return null;
  }
}

/// Navigation references are scoped to the account; the API still checks ownership.
class RecentSeparations {
  final int userId;
  final FlutterSecureStorage storage;
  const RecentSeparations(
    this.userId, {
    this.storage = const FlutterSecureStorage(),
  });
  String get key => 'buyer.$userId.separations';

  /// Newest first.
  Future<List<RecentSeparation>> read() async {
    final value = await storage.read(key: key);
    if (value == null) return [];
    return [
      for (final entry in jsonDecode(value) as List)
        ?RecentSeparation.fromJson(entry),
    ];
  }

  Future<void> remember(RecentSeparation separation) async {
    final previous = await read();
    await storage.write(
      key: key,
      value: jsonEncode([
        separation.toJson(),
        for (final entry in previous)
          if (entry.transactionId != separation.transactionId) entry.toJson(),
      ]),
    );
  }
}
