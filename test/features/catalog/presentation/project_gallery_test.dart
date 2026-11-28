import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inmonode/features/catalog/application/get_project_detail_use_case.dart';
import 'package:inmonode/features/catalog/domain/project.dart';
import 'package:inmonode/features/catalog/presentation/project_detail_page.dart';
import 'package:inmonode/features/catalog/presentation/project_detail_view_model.dart';
import 'package:inmonode/features/catalog/presentation/project_gallery.dart';

import '../catalog_fakes.dart';

Project withImages(String? cover, List<String> images) {
  final project = testProject();
  return Project(
    id: project.id,
    name: project.name,
    location: project.location,
    coverImageUrl: cover,
    financingRules: project.financingRules,
    stages: project.stages,
    images: images,
  );
}

void main() {
  Future<void> open(WidgetTester tester, Project project) async {
    final repository = FakeProjectRepository()
      ..onGetProject = ((_) async => project)
      ..onGetLots = ((_) async => [testLot()]);
    final viewModel = ProjectDetailViewModel(getProjectDetail: GetProjectDetailUseCase(repository: repository));
    await tester.pumpWidget(MaterialApp(home: ProjectDetailPage(summary: testSummary(), viewModel: viewModel)));
    await tester.pumpAndSettle();
  }

  Finder inHeader(Finder finder) => find.descendant(of: find.byType(ProjectGallery), matching: finder);

  testWidgets('the header is a gallery of the project photographs, the cover first (US-57, Scenario 2)', (
    tester,
  ) async {
    await open(
      tester,
      withImages('https://cdn.test/cover.jpg', ['https://cdn.test/a.jpg', 'https://cdn.test/cover.jpg', 'https://cdn.test/b.png']),
    );

    final gallery = tester.widget<ProjectGallery>(find.byType(ProjectGallery));
    expect(gallery.images, ['https://cdn.test/cover.jpg', 'https://cdn.test/a.jpg', 'https://cdn.test/b.png']);
    expect(inHeader(find.byType(PageView)), findsOneWidget);
    expect(inHeader(find.text('1 / 3')), findsOneWidget);

    await tester.tap(find.byTooltip('Fotografía siguiente'));
    await tester.pumpAndSettle();
    expect(inHeader(find.text('2 / 3')), findsOneWidget);

    await tester.tap(find.byTooltip('Fotografía anterior'));
    await tester.pumpAndSettle();
    expect(inHeader(find.text('1 / 3')), findsOneWidget);
  });

  testWidgets('a project without photographs shows a backdrop with its name and location (US-57, Scenario 3)', (
    tester,
  ) async {
    await open(tester, withImages(null, const []));

    expect(inHeader(find.byType(PageView)), findsNothing);
    expect(inHeader(find.byType(ProjectBackdrop)), findsOneWidget);
    expect(inHeader(find.text('Villa del Sol')), findsOneWidget);
    expect(inHeader(find.text('Carabayllo, Lima')), findsOneWidget);
  });

  testWidgets('a photograph that cannot load shows the backdrop instead of a broken image', (tester) async {
    // The test environment answers every image request with an error.
    await open(tester, withImages('https://cdn.test/missing.jpg', const []));

    expect(inHeader(find.byType(ProjectBackdrop)), findsOneWidget);
    expect(inHeader(find.text('Villa del Sol')), findsOneWidget);
    expect(find.byTooltip('Fotografía siguiente'), findsNothing, reason: 'a single photograph needs no arrows');
  });

  test('the gallery skips empty links and repeated photographs', () {
    expect(ProjectGallery.imagesOf('', ['', 'https://cdn.test/a.jpg', 'https://cdn.test/a.jpg']), [
      'https://cdn.test/a.jpg',
    ]);
    expect(ProjectGallery.imagesOf(null, const []), isEmpty);
  });
}
