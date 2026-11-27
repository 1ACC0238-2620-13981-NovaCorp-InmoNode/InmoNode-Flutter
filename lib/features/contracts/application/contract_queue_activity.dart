import 'package:flutter/foundation.dart';

/// Tells the contract queue that finance approved a voucher: its reservation can get its contract now.
///
/// "Contratos" stays alive while finance moves between sections, so it reloads on this signal instead of
/// showing what it read when the session started.
class ContractQueueActivity extends ChangeNotifier {
  void changed() => notifyListeners();
}
