import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inmonode/features/catalog/application/get_project_detail_use_case.dart';
import 'package:inmonode/features/catalog/domain/lot.dart';
import 'package:inmonode/features/catalog/presentation/project_detail_page.dart';
import 'package:inmonode/features/catalog/presentation/project_detail_view_model.dart';

import '../catalog_fakes.dart';

void main() {
  testWidgets('the price filter reads an amount typed with thousands separators', (tester) async {
    // The whole page at once: the lots are listed below the gallery and the financing rules.
    tester.view.physicalSize = const Size(1000, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repository = FakeProjectRepository()
      ..onGetProject = ((_) async => testProject())
      ..onGetLots = ((_) async => [
        testLot(),
        const Lot(id: 2, code: 'B-07', area: 160, price: 62000, currency: 'PEN', status: LotStatus.available),
      ]);
    final viewModel = ProjectDetailViewModel(getProjectDetail: GetProjectDetailUseCase(repository: repository));
    await tester.pumpWidget(MaterialApp(home: ProjectDetailPage(summary: testSummary(), viewModel: viewModel)));
    await tester.pumpAndSettle();
    expect(find.text('Lote A-01'), findsOneWidget);
    expect(find.text('Lote B-07'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextField, 'Precio máximo (S/)'), '45,000');
    await tester.pumpAndSettle();

    expect(find.text('Lote A-01'), findsOneWidget);
    expect(find.text('Lote B-07'), findsNothing);

    await tester.enterText(find.widgetWithText(TextField, 'Precio máximo (S/)'), '1,000');
    await tester.pumpAndSettle();

    expect(find.text('Ningún lote coincide con los filtros.'), findsOneWidget);
  });

  testWidgets('the header counts the lots as they are now, not as the catalog card did', (tester) async {
    final repository = FakeProjectRepository()
      ..onGetProject = ((_) async => testProject())
      ..onGetLots = ((_) async => [testLot(), testLot(id: 2, code: 'A-02', status: LotStatus.reserved)]);
    final viewModel = ProjectDetailViewModel(getProjectDetail: GetProjectDetailUseCase(repository: repository));
    await tester.pumpWidget(
      MaterialApp(
        home: ProjectDetailPage(
          summary: testSummary(totalLots: 2, availabilityPercentage: 100),
          viewModel: viewModel,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('1 de 2 lotes disponibles (50 %)'), findsOneWidget);
  });
}
