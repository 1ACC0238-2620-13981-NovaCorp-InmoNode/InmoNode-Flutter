import 'package:flutter_test/flutter_test.dart';
import 'package:inmonode/features/contracts/application/generate_contract_use_case.dart';
import 'package:inmonode/features/contracts/application/issue_contract_use_case.dart';
import 'package:inmonode/features/contracts/domain/contract_draft.dart';

import '../contracts_fakes.dart';

void main() {
  group('GenerateContractUseCase', () {
    test('reads the request again until its PDF is ready', () async {
      final repository = FakeContractIssuingRepository(processingReadings: 2);
      final useCase = GenerateContractUseCase(repository: repository, interval: Duration.zero);

      final draft = await useCase.execute('tx-1');

      expect(repository.requested, ['tx-1']);
      expect(draft.isReady, isTrue);
      expect(draft.sizeBytes, 52000);
      expect(repository.readings['request-1'], 3);
    });

    test('gives the PDF back still in process after its readings', () async {
      final repository = FakeContractIssuingRepository(processingReadings: 10);
      final useCase = GenerateContractUseCase(repository: repository, interval: Duration.zero, readings: 3);

      final draft = await useCase.execute('tx-1');

      expect(draft.isProcessing, isTrue);
      expect(repository.readings['request-1'], 3);

      // The back office keeps waiting for it later.
      final later = await GenerateContractUseCase(repository: repository, interval: Duration.zero).refresh(draft);
      expect(later.isReady, isTrue);
    });

    test('stops at a failed PDF with its reason', () async {
      final repository = FakeContractIssuingRepository(outcome: ContractDraftStatus.failed);
      final useCase = GenerateContractUseCase(repository: repository, interval: Duration.zero);

      final draft = await useCase.execute('tx-1');

      expect(draft.hasFailed, isTrue);
      expect(draft.failureCode, 'DOCUMENT_GENERATION_TIMEOUT');
    });

    test('a refresh of a ready PDF brings a new link', () async {
      final repository = FakeContractIssuingRepository();
      final useCase = GenerateContractUseCase(repository: repository, interval: Duration.zero);
      final draft = await useCase.execute('tx-1');

      final again = await useCase.refresh(draft);

      expect(again.downloadUrl, isNot(draft.downloadUrl));
    });
  });

  group('IssueContractUseCase', () {
    test('issues with the ready PDF', () async {
      final repository = FakeContractIssuingRepository();
      final draft = await GenerateContractUseCase(repository: repository, interval: Duration.zero).execute('tx-1');

      await IssueContractUseCase(repository: repository).execute('tx-1', draft);

      expect(repository.issued.single.$1, 'tx-1');
      expect(repository.issued.single.$2.requestId, 'request-1');
      expect(repository.queue, isEmpty);
    });

    test('refuses a PDF that is not ready without asking the Web Services', () async {
      final repository = FakeContractIssuingRepository();
      const draft = ContractDraft(requestId: 'request-1', status: ContractDraftStatus.processing);

      await expectLater(IssueContractUseCase(repository: repository).execute('tx-1', draft), throwsArgumentError);
      expect(repository.issued, isEmpty);
    });
  });
}
