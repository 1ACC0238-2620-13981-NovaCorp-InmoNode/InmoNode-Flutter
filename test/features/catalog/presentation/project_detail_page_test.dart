import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inmonode/features/catalog/application/get_project_detail_use_case.dart';
import 'package:inmonode/features/catalog/domain/lot.dart';
import 'package:inmonode/features/catalog/presentation/lot_map.dart';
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

    expect(find.textContaining('No hay lotes en stock con estas características.'), findsOneWidget);
  });

  // A square lot of 10 × 10 units whose lower left corner is at [x], so the plan has a geometry to draw.
  List<List<double>> square(double x) => [
    [x, 0],
    [x + 10, 0],
    [x + 10, 10],
    [x, 10],
    [x, 0],
  ];

  Future<void> openWithLots(WidgetTester tester, List<Lot> lots) async {
    tester.view.physicalSize = const Size(1000, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repository = FakeProjectRepository()
      ..onGetProject = ((_) async => testProject())
      ..onGetLots = ((_) async => lots);
    final viewModel = ProjectDetailViewModel(getProjectDetail: GetProjectDetailUseCase(repository: repository));
    await tester.pumpWidget(MaterialApp(home: ProjectDetailPage(summary: testSummary(), viewModel: viewModel)));
    await tester.pumpAndSettle();
  }

  final rangeLots = [
    Lot(id: 1, code: 'A-01', area: 110, price: 40000, currency: 'PEN', status: LotStatus.available, boundary: square(0)),
    Lot(id: 2, code: 'A-02', area: 130, price: 45000, currency: 'PEN', status: LotStatus.available, boundary: square(10)),
    Lot(id: 3, code: 'A-03', area: 145, price: 52000, currency: 'PEN', status: LotStatus.sold, boundary: square(20)),
    Lot(id: 4, code: 'A-04', area: 170, price: 62000, currency: 'PEN', status: LotStatus.available, boundary: square(30)),
  ];

  testWidgets('an area range isolates its lots on the plan and in the list (US-16, Scenario 1)', (tester) async {
    await openWithLots(tester, rangeLots);
    final map = find.byType(LotMap);
    expect(tester.widget<LotMap>(map).matching, isNull);
    expect(find.text('Fuera del filtro'), findsNothing);

    await tester.enterText(find.widgetWithText(TextField, 'Área desde (m²)'), '120');
    await tester.enterText(find.widgetWithText(TextField, 'Área hasta (m²)'), '150');
    await tester.pumpAndSettle();

    final plan = tester.widget<LotMap>(map);
    expect(plan.lots, hasLength(4), reason: 'every lot stays on the plan');
    expect(plan.matching!.map((lot) => lot.code), unorderedEquals(['A-02', 'A-03']));
    expect(plan.colorOf(rangeLots[0]), LotMap.filteredOut);
    expect(plan.colorOf(rangeLots[1]), LotMap.available);
    expect(plan.colorOf(rangeLots[2]), LotMap.unavailable);
    expect(find.text('Fuera del filtro'), findsOneWidget);
    expect(find.text('Lote A-01'), findsNothing);
    expect(find.text('Lote A-02'), findsOneWidget);
    expect(find.text('Lote A-03'), findsOneWidget);
    expect(find.text('Lote A-04'), findsNothing);
  });

  testWidgets('a range without lots greys the whole plan and says there is no stock (US-16, Scenario 2)', (tester) async {
    await openWithLots(tester, rangeLots);

    await tester.enterText(find.widgetWithText(TextField, 'Área desde (m²)'), '300');
    await tester.pumpAndSettle();

    final plan = tester.widget<LotMap>(find.byType(LotMap));
    expect(plan.matching, isEmpty);
    expect(rangeLots.map(plan.colorOf), everyElement(LotMap.filteredOut));
    expect(find.textContaining('No hay lotes en stock con estas características.'), findsOneWidget);
  });

  testWidgets('a backwards range points at the bound to fix', (tester) async {
    await openWithLots(tester, rangeLots);

    await tester.enterText(find.widgetWithText(TextField, 'Área desde (m²)'), '150');
    await tester.enterText(find.widgetWithText(TextField, 'Área hasta (m²)'), '120');
    await tester.pumpAndSettle();

    expect(find.text('No puede ser menor que el área desde.'), findsOneWidget);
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
