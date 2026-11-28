import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:inmonode/features/catalog/domain/lot.dart';
import 'package:inmonode/features/quotations/domain/quotation.dart';
import 'package:inmonode/features/separations/infrastructure/buyer_api.dart';

import 'in_memory_catalog.dart';
import 'in_memory_quotations.dart';

/// The Web Services a buyer uses after the simulation, kept in memory with their rules: a separation blocks an
/// available lot for one hour and refuses one another operation took; a voucher needs its file in the file
/// repository and waits for the back office; the contract is in preparation once the payment is verified and
/// can be read and agreed to once issued; an account statement adds up what was paid and what is owed.
///
/// The app reaches them through its real [BuyerApi], so every request is an HTTP request with its JSON.
class InMemoryBuyerServices {
  static const Duration lockDuration = Duration(hours: 1);
  static const String fileHost = 'files.inmonode.test';

  final InMemoryCatalog catalog;
  final InMemoryQuotations quotations;
  final List<StoredSeparation> separations = [];

  /// The buyer's document, name, phone and photo of the document, once a separation registered them (US-19,
  /// Scenario 3); null before the first one.
  Map<String, dynamic>? profile;

  /// The files the app sent to the file repository, by path.
  final Map<String, http.Request> files = {};

  late final BuyerApi api = BuyerApi(MockClient(_handle));

  /// The file repository, which the app reaches with a client of its own.
  late final http.Client fileRepository = MockClient(_store);

  int _nextSeparation = 1;
  int _nextContract = 41;
  int _nextStatement = 1;

  InMemoryBuyerServices(this.catalog, this.quotations);

  /// The latest separation of the lot [code].
  StoredSeparation separationOf(String code) =>
      separations.where((separation) => separation.lot.code == code).lastOrNull ??
      (throw StateError('No separation of the lot $code'));

  /// The back office approves the voucher waiting for verification, or the payment if none was attached.
  void verifyPayment(StoredSeparation separation) {
    for (final evidence in separation.evidences) {
      if (evidence['status'] == 'PENDING') evidence['status'] = 'APPROVED';
    }
    separation.status = 'VERIFIED';
    separation.lot.status = LotStatus.reserved;
  }

  void issueContract(StoredSeparation separation) {
    if (separation.status != 'VERIFIED') verifyPayment(separation);
    separation.contractId = _nextContract++;
    separation.issuedAt = DateTime.now().toUtc();
  }

  /// A lot the buyer already owns: separated, paid, its contract issued and its account statement open.
  StoredStatement own(StoredLot lot, {required double downPayment, required List<double> installments}) {
    final now = DateTime.now();
    final separation = _separate(lot, downPayment: downPayment, at: now.toUtc());
    issueContract(separation);
    lot.status = LotStatus.sold;
    final statement = separation.statement = StoredStatement(
      id: _nextStatement++,
      downPayment: downPayment,
      installments: [
        for (final (index, amount) in installments.indexed)
          StoredInstallment(
            number: index + 1,
            dueDate: DateTime(now.year, now.month + index + 1, 15),
            amount: amount,
          ),
      ],
    );
    return statement;
  }

  StoredSeparation _separate(StoredLot lot, {required double downPayment, required DateTime at, Quotation? quotation}) {
    final number = _nextSeparation++;
    final separation = StoredSeparation(
      transactionId: '${(0x3f2a9c10 + number).toRadixString(16)}-0000-4000-8000-${'$number'.padLeft(12, '0')}',
      lot: lot,
      project: catalog.projects.firstWhere((project) => project.id == lot.projectId),
      quotationId: quotation?.id,
      downPayment: downPayment,
      requestedAt: at,
    );
    separations.add(separation);
    return separation;
  }

  /// The data an earlier separation registered, with the photo of the document already in the file repository.
  void registerProfile({required String document, required String name, required String phone}) {
    profile = {
      'documentType': document.length == 11 ? 'RUC' : 'DNI',
      'documentNumber': document,
      'fullName': name,
      'phone': phone,
      'identityDocument': _photoOf({'documentId': 'earlier-photo', 'contentType': 'image/jpeg', 'sizeBytes': 2048}),
    };
  }

  StoredSeparation? _byTransaction(String transactionId) =>
      separations.where((separation) => separation.transactionId == transactionId).firstOrNull;

  Future<http.Response> _handle(http.Request request) async {
    final path = request.url.path.replaceFirst(RegExp(r'^.*/api/v1/'), '');
    final body = request.body.isEmpty ? null : jsonDecode(request.body) as Map<String, dynamic>;
    return switch ((request.method, path.split('/'))) {
      ('GET', ['buyer-profile']) =>
        profile == null ? _error(404, 'BUYER_PROFILE_NOT_FOUND', 'Recurso no encontrado') : _json(profile),
      ('POST', ['buyer-profile', 'identity-document', 'upload-url']) => _json({
        'uploadUrl': 'https://$fileHost/buyer-profiles/${body!['documentId']}?signature=acceptance',
        'objectKey': 'buyer-profiles/${body['documentId']}',
        'headers': {'Content-Type': body['contentType']},
      }),
      ('PUT', ['buyer-profile']) => _saveProfile(body!),
      ('POST', ['lots', final lotId, 'separation-requests']) => _requestSeparation(int.parse(lotId), body!),
      ('GET', ['reservations', final transactionId, 'payment-evidences']) => _withSeparation(transactionId, _payments),
      ('GET', ['reservations', final transactionId, 'contract']) => _withSeparation(transactionId, _contract),
      ('GET', ['reservations', final transactionId, 'account-statement']) => _withSeparation(
        transactionId,
        (separation) => separation.statement == null
            ? _error(404, 'ACCOUNT_STATEMENT_NOT_FOUND', 'Recurso no encontrado')
            : _json(separation.statement!.toJson(separation)),
      ),
      ('POST', ['contracts', final contractId, 'acknowledgment']) => _acknowledge(int.parse(contractId)),
      ('POST', ['vouchers', 'upload-url']) => _uploadUrl(body!),
      ('POST', ['vouchers']) => _registerVoucher(body!),
      ('GET', ['account-statements']) => _portfolio(),
      _ => _error(404, 'NOT_FOUND', 'Recurso no encontrado'),
    };
  }

  http.Response _withSeparation(String transactionId, http.Response Function(StoredSeparation separation) answer) {
    final separation = _byTransaction(transactionId);
    return separation == null ? _error(404, 'RESERVATION_NOT_FOUND', 'Recurso no encontrado') : answer(separation);
  }

  /// `POST /lots/{lotId}/separation-requests` (US-19).
  http.Response _requestSeparation(int lotId, Map<String, dynamic> body) {
    final lot = catalog.lots.where((lot) => lot.id == lotId).firstOrNull;
    if (lot == null) return _error(404, 'LOT_NOT_FOUND', 'Recurso no encontrado');
    final quotation = quotations.issued[body['quotationId']];
    if (quotation == null || quotation.lotId != lotId) {
      return _error(404, 'QUOTATION_NOT_FOUND', 'Recurso no encontrado');
    }
    final now = DateTime.now().toUtc();
    if (now.isAfter(quotation.validUntil)) {
      return _error(
        422,
        'BUSINESS_RULE_VIOLATION',
        'Violación de regla de negocio',
        'quotation ${quotation.id} expired at ${quotation.validUntil.toIso8601String()}; simulate the financing again',
      );
    }
    if (profile == null) {
      return _error(
        422,
        'BUYER_PROFILE_REQUIRED',
        'Antes de separar tu primer lote, registra tu documento, nombre completo, teléfono y una foto de tu '
            'documento de identidad',
      );
    }
    if (lot.status != LotStatus.available) {
      return _error(
        409,
        'LOT_CONFLICT',
        'El lote ya no está disponible; elige otro lote',
        'lot ${lot.code} was taken by another operation; choose another lot',
      );
    }
    lot.status = LotStatus.blocked;
    final separation = _separate(lot, downPayment: quotation.initialPayment, at: now, quotation: quotation);
    return _json({
      'id': separations.length,
      'transactionId': separation.transactionId,
      'lotId': lot.id,
      'quotationId': quotation.id,
      'status': 'BLOCKED',
      'initialAmount': separation.downPayment,
      'currency': InMemoryCatalog.currency,
      'requestedAt': now.toIso8601String(),
      'lockExpiresAt': separation.lockExpiresAt.toIso8601String(),
    }, 201);
  }

  /// `PUT /buyer-profile` (US-19, Scenario 3): the first time the photo is required, and it must be in the file
  /// repository; later, a profile without a photo keeps the registered one.
  http.Response _saveProfile(Map<String, dynamic> body) {
    final photo = body['identityDocument'] as Map<String, dynamic>?;
    if (photo == null && profile == null) {
      return _error(400, 'VALIDATION_ERROR', 'La solicitud no es válida', 'identityDocument: the photo is required');
    }
    if (photo != null && files['/buyer-profiles/${photo['documentId']}']?.bodyBytes.length != photo['sizeBytes']) {
      return _error(400, 'IDENTITY_DOCUMENT_FILE_NOT_UPLOADED', 'La foto no está en el repositorio de archivos');
    }
    profile = {
      'documentType': body['documentType'],
      'documentNumber': body['documentNumber'],
      'fullName': body['fullName'],
      'phone': body['phone'],
      'identityDocument': photo == null ? profile!['identityDocument'] : _photoOf(photo),
    };
    return _json(profile);
  }

  static Map<String, dynamic> _photoOf(Map<String, dynamic> photo) => {
    ...photo,
    'url': 'https://$fileHost/buyer-profiles/${photo['documentId']}?signature=acceptance',
    'urlExpiresAt': DateTime.now().toUtc().add(const Duration(minutes: 10)).toIso8601String(),
  };

  http.Response _payments(StoredSeparation separation) => _json({
    'transactionId': separation.transactionId,
    'status': separation.status,
    'initialAmount': separation.downPayment,
    'currency': InMemoryCatalog.currency,
    'waitingUntil': separation.waitsForVoucher ? separation.lockExpiresAt.toIso8601String() : null,
    'evidences': separation.evidences.reversed.toList(),
    'totalCount': separation.evidences.length,
    'page': 1,
    'limit': 20,
  });

  /// `GET /reservations/{transactionId}/contract` (US-21).
  http.Response _contract(StoredSeparation separation) {
    final contractId = separation.contractId;
    if (contractId == null) {
      return _json({
        'transactionId': separation.transactionId,
        'availability': separation.status == 'VERIFIED' ? 'IN_PREPARATION' : 'NOT_AVAILABLE',
      });
    }
    return _json({
      'transactionId': separation.transactionId,
      'availability': 'ISSUED',
      'contractId': contractId,
      'issuedAt': separation.issuedAt!.toIso8601String(),
      'downloadUrl': contractUrl(contractId),
      'downloadExpiresAt': DateTime.now().toUtc().add(const Duration(minutes: 15)).toIso8601String(),
      'acknowledgedAt': separation.acknowledgedAt?.toIso8601String(),
      'status': 'ISSUED',
    });
  }

  /// The signed link of the issued contract [contractId].
  static String contractUrl(int contractId) => 'https://$fileHost/contracts/$contractId.pdf?signature=acceptance';

  /// `POST /contracts/{contractId}/acknowledgment` (US-22).
  http.Response _acknowledge(int contractId) {
    final separation = separations.where((separation) => separation.contractId == contractId).firstOrNull;
    if (separation == null) return _error(404, 'CONTRACT_NOT_FOUND', 'Recurso no encontrado');
    separation.acknowledgedAt ??= DateTime.now().toUtc();
    return _json({'contractId': contractId, 'acknowledgedAt': separation.acknowledgedAt!.toIso8601String()});
  }

  /// `POST /vouchers/upload-url` (US-20): a signed PUT of the file repository.
  http.Response _uploadUrl(Map<String, dynamic> body) {
    final separation = _byTransaction(body['reservationId'] as String);
    if (separation == null) return _error(404, 'RESERVATION_NOT_FOUND', 'Recurso no encontrado');
    if (!separation.waitsForVoucher) {
      return _error(422, 'BUSINESS_RULE_VIOLATION', 'Violación de regla de negocio', 'no voucher is expected');
    }
    return _json({
      'voucherId': body['voucherId'],
      'uploadUrl': 'https://$fileHost/vouchers/${body['voucherId']}?signature=acceptance',
      'headers': {'Content-Type': body['contentType']},
    });
  }

  /// `POST /vouchers` (US-20): registers a voucher whose file is already in the file repository.
  http.Response _registerVoucher(Map<String, dynamic> body) {
    final separation = _byTransaction(body['reservationId'] as String);
    if (separation == null) return _error(404, 'RESERVATION_NOT_FOUND', 'Recurso no encontrado');
    final file = files['/vouchers/${body['voucherId']}'];
    if (file == null || file.bodyBytes.length != body['sizeBytes']) {
      return _error(422, 'BUSINESS_RULE_VIOLATION', 'Violación de regla de negocio', 'the voucher file was not uploaded');
    }
    separation.evidences.add({
      'id': body['voucherId'],
      'amount': body['amount'],
      'currency': body['currency'],
      'operationCode': body['operationCode'],
      'operationDate': body['operationDate'],
      'status': 'PENDING',
      'late': false,
      'rejectionReason': null,
      'downloadUrl': null,
    });
    separation.status = 'PENDING_VERIFICATION';
    separation.lot.status = LotStatus.pendingVerification;
    return _json({'voucherId': body['voucherId'], 'status': 'PENDING'}, 201);
  }

  /// `GET /account-statements` (US-27).
  http.Response _portfolio() {
    final owned = [
      for (final separation in separations)
        if (separation.statement != null) separation,
    ];
    final invested = owned.fold<double>(0, (sum, separation) => sum + separation.statement!.paidAmount);
    final debt = owned.fold<double>(0, (sum, separation) => sum + separation.statement!.balance);
    return _json({
      'totals': [
        if (owned.isNotEmpty)
          {
            'currency': InMemoryCatalog.currency,
            'lots': owned.length,
            'invested': invested,
            'debt': debt,
            'progressPercentage': _percentage(invested, invested + debt),
          },
      ],
      'statements': [for (final separation in owned) separation.statement!.toSummaryJson(separation)],
    });
  }

  Future<http.Response> _store(http.Request request) async {
    if (request.method != 'PUT' || request.url.host != fileHost || request.url.queryParameters['signature'] == null) {
      return http.Response('Forbidden', 403);
    }
    files[request.url.path] = request;
    return http.Response('', 200);
  }
}

double _percentage(double part, double whole) => whole == 0 ? 0 : (part * 1000 / whole).round() / 10;

http.Response _json(Object? body, [int status = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status, headers: {'content-type': 'application/json'});

http.Response _error(int status, String code, String message, [String? details]) =>
    _json({'code': code, 'message': message, 'details': details}, status);

String _date(DateTime day) =>
    '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';

class StoredSeparation {
  final String transactionId;
  final StoredLot lot;
  final StoredProject project;
  final int? quotationId;
  final double downPayment;
  final DateTime requestedAt;

  /// BLOCKED, PENDING_VERIFICATION, VERIFIED or REJECTED.
  String status = 'BLOCKED';
  final List<Map<String, dynamic>> evidences = [];
  int? contractId;
  DateTime? issuedAt;
  DateTime? acknowledgedAt;
  StoredStatement? statement;

  StoredSeparation({
    required this.transactionId,
    required this.lot,
    required this.project,
    required this.quotationId,
    required this.downPayment,
    required this.requestedAt,
  });

  DateTime get lockExpiresAt => requestedAt.add(InMemoryBuyerServices.lockDuration);

  bool get waitsForVoucher => status == 'BLOCKED' || status == 'REJECTED';
}

class StoredStatement {
  final int id;
  final double downPayment;
  final List<StoredInstallment> installments;

  StoredStatement({required this.id, required this.downPayment, required this.installments});

  /// The buyer pays the first [count] installments not paid yet.
  void pay(int count) {
    for (final installment in installments.where((installment) => installment.paidAt == null).take(count)) {
      installment.paidAt = DateTime.now().toUtc();
    }
  }

  double get totalAmount => installments.fold(downPayment, (sum, installment) => sum + installment.amount);

  double get paidAmount => installments.fold(
    downPayment,
    (sum, installment) => installment.paidAt == null ? sum : sum + installment.amount,
  );

  double get balance => totalAmount - paidAmount;

  bool get fullyPaid => installments.every((installment) => installment.paidAt != null);

  StoredInstallment? get next => installments.where((installment) => installment.paidAt == null).firstOrNull;

  Map<String, dynamic> toSummaryJson(StoredSeparation separation) => {
    'id': id,
    'transactionId': separation.transactionId,
    'projectId': separation.project.id,
    'projectName': separation.project.name,
    'lotId': separation.lot.id,
    'lotCode': separation.lot.code,
    'currency': InMemoryCatalog.currency,
    'lotPrice': separation.lot.price,
    'totalAmount': totalAmount,
    'paidAmount': paidAmount,
    'balance': balance,
    'progressPercentage': _percentage(paidAmount, totalAmount),
    'fullyPaid': fullyPaid,
    'overdueInstallments': 0,
    'nextInstallment': next == null
        ? null
        : {'number': next!.number, 'dueDate': _date(next!.dueDate), 'amountDue': next!.amount, 'status': 'PENDING'},
    'dueSoon': false,
  };

  Map<String, dynamic> toJson(StoredSeparation separation) => {
    ...toSummaryJson(separation),
    'initialPayment': downPayment,
    'installments': [
      for (final installment in installments)
        {
          'number': installment.number,
          'dueDate': _date(installment.dueDate),
          'amount': installment.amount,
          'principal': installment.amount,
          'interest': 0,
          'penalty': 0,
          'amountDue': installment.amount,
          'status': installment.paidAt == null ? 'PENDING' : 'PAID',
          'paidAt': installment.paidAt?.toIso8601String(),
          'paidAmount': installment.paidAt == null ? null : installment.amount,
        },
    ],
  };
}

class StoredInstallment {
  final int number;
  final DateTime dueDate;
  final double amount;
  DateTime? paidAt;

  StoredInstallment({required this.number, required this.dueDate, required this.amount});
}
