import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inmonode/features/contracts/application/contract_queue_activity.dart';
import 'package:inmonode/features/contracts/domain/contract_draft.dart';
import 'package:inmonode/features/contracts/domain/contract_rejection.dart';
import 'package:inmonode/features/contracts/domain/contract_to_issue.dart';
import 'package:inmonode/features/contracts/presentation/contract_labels.dart';
import 'package:inmonode/features/contracts/presentation/contracts_page.dart';

import '../contracts_fakes.dart';

void main() {
  Future<void> showPage(
    WidgetTester tester,
    FakeContractIssuingRepository repository, {
    List<String>? opened,
    ContractQueueActivity? activity,
  }) async {
    // The whole card at once, with its buttons.
    tester.view.physicalSize = const Size(1200, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: ContractsPage(
          createViewModel: () => contractsViewModel(repository, opened: opened),
          activity: activity,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('finance generates the PDF, reads it and issues the contract', (tester) async {
    final repository = FakeContractIssuingRepository();
    final opened = <String>[];
    await showPage(tester, repository, opened: opened);

    expect(find.text('1 contrato por emitir'), findsOneWidget);
    expect(find.text('Lote A-02 · Villa del Sol'), findsOneWidget);
    expect(find.text('Comprador: comprador@example.test'), findsOneWidget);
    expect(find.text('Inicial verificada: S/ 6,200.00 el 27/11/2026 17:15'), findsOneWidget);
    expect(find.text('Co-propietario: Ana Torres (DNI 45678912)'), findsOneWidget);
    expect(find.text('Emitir contrato'), findsNothing);

    await tester.tap(find.text('Generar contrato'));
    await tester.pumpAndSettle();
    expect(find.text('PDF listo (51 KB). Revísalo antes de emitirlo.'), findsOneWidget);

    // The link is read again when it is opened: each one lasts 10 minutes.
    await tester.tap(find.text('Ver PDF'));
    await tester.pumpAndSettle();
    expect(opened, ['https://files.test/request-1/3']);

    await tester.tap(find.text('Emitir contrato'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(repository.issued, isEmpty);

    await tester.tap(find.text('Emitir contrato'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Emitir'));
    await tester.pumpAndSettle();

    expect(repository.issued.single.$1, 'tx-1');
    expect(repository.issued.single.$2.sizeBytes, 52000);
    expect(find.text('Contrato del lote A-02 emitido. Se enviará a firma electrónica.'), findsOneWidget);
    expect(find.text('0 contratos por emitir'), findsOneWidget);
  });

  testWidgets('a failed PDF says why and can be generated again', (tester) async {
    final repository = FakeContractIssuingRepository(outcome: ContractDraftStatus.failed);
    await showPage(tester, repository);

    await tester.tap(find.text('Generar contrato'));
    await tester.pumpAndSettle();

    expect(find.text('La generación del PDF tardó demasiado. Vuelve a generarlo.'), findsOneWidget);
    expect(find.text('Emitir contrato'), findsNothing);

    repository.outcome = ContractDraftStatus.ready;
    await tester.tap(find.text('Generar de nuevo'));
    await tester.pumpAndSettle();

    expect(repository.requested, ['tx-1', 'tx-1']);
    expect(find.text('Emitir contrato'), findsOneWidget);
  });

  testWidgets('a PDF still in process can be checked again', (tester) async {
    final repository = FakeContractIssuingRepository(processingReadings: 8);
    await showPage(tester, repository);

    await tester.tap(find.text('Generar contrato'));
    await tester.pumpAndSettle();
    expect(find.text('El PDF sigue en proceso. Consulta de nuevo en unos segundos.'), findsOneWidget);

    await tester.tap(find.text('Consultar de nuevo'));
    await tester.pumpAndSettle();

    expect(find.text('Emitir contrato'), findsOneWidget);
  });

  testWidgets('a contract someone else issued is reported on its card', (tester) async {
    final repository = FakeContractIssuingRepository()..issueError = const ContractAlreadyIssued();
    await showPage(tester, repository);

    await tester.tap(find.text('Generar contrato'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Emitir contrato'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Emitir'));
    await tester.pumpAndSettle();

    expect(find.text('El contrato de esta separación ya fue emitido. Actualiza la lista.'), findsOneWidget);
    expect(find.textContaining('emitido. Se enviará'), findsNothing);
  });

  testWidgets('an approved voucher brings its reservation to the queue', (tester) async {
    final repository = FakeContractIssuingRepository(queue: []);
    final activity = ContractQueueActivity();
    await showPage(tester, repository, activity: activity);
    expect(find.text('0 contratos por emitir'), findsOneWidget);

    repository.queue = [testContract(withCoOwner: false)];
    activity.changed();
    await tester.pumpAndSettle();

    expect(find.text('1 contrato por emitir'), findsOneWidget);
    expect(find.text('Sin co-propietario'), findsOneWidget);
  });

  test('labels', () {
    expect(ContractLabels.queueCount(2), '2 contratos por emitir');
    expect(ContractLabels.size(1024), '1 KB');
    expect(ContractLabels.size(1025), '2 KB');
    expect(ContractLabels.draftFailure(null), 'No se pudo generar el PDF. Vuelve a generarlo.');
    expect(
      ContractLabels.draftFailure('DOCUMENT_GENERATION_EXPIRED'),
      'La solicitud del PDF venció sin terminar. Vuelve a generarlo.',
    );
  });

  test('the buyer reads as the contract names them: by their registered data, with their account (US-19)', () {
    const registered = ContractBuyer(fullName: 'Luis Quispe', documentType: 'DNI', documentNumber: '70123456');
    final contract = testContract();

    expect(ContractLabels.buyer(contract), 'comprador@example.test');
    expect(
      ContractLabels.buyer(
        ContractToIssue(
          transactionId: contract.transactionId,
          projectName: contract.projectName,
          lotCode: contract.lotCode,
          buyerEmail: contract.buyerEmail,
          initialAmount: contract.initialAmount,
          currency: contract.currency,
          verifiedAt: contract.verifiedAt,
          buyer: registered,
        ),
      ),
      'Luis Quispe (DNI 70123456) · comprador@example.test',
    );
    expect(
      ContractLabels.buyer(
        ContractToIssue(
          transactionId: 'tx-2',
          projectName: 'Villa del Sol',
          lotCode: 'A-03',
          initialAmount: 6200,
          currency: 'PEN',
          verifiedAt: contract.verifiedAt,
          buyer: registered,
        ),
      ),
      'Luis Quispe (DNI 70123456)',
    );
    expect(
      ContractLabels.buyer(
        ContractToIssue(
          transactionId: 'tx-3',
          projectName: 'Villa del Sol',
          lotCode: 'A-04',
          initialAmount: 6200,
          currency: 'PEN',
          verifiedAt: contract.verifiedAt,
        ),
      ),
      'cuenta eliminada',
    );
  });
}
