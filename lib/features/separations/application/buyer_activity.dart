import 'package:flutter/foundation.dart';

/// Tells the pages that list the buyer's lots that something changed: a new separation, a voucher, a
/// co-owner, the agreement to a contract or a payment.
///
/// "Mis lotes" stays alive while the buyer moves between sections, so it reloads on this signal instead of
/// showing what it read when the session started.
class BuyerActivity extends ChangeNotifier {
  void changed() => notifyListeners();
}
