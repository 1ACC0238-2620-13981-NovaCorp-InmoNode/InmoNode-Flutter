import 'package:flutter/material.dart';

import '../infrastructure/project_events.dart';

import 'package:inmonode/features/separations/infrastructure/buyer_api.dart';

import 'lot_map.dart';

import 'package:inmonode/core/di/dependency_injection.dart';
import 'package:inmonode/core/formatting/formats.dart';
import 'package:inmonode/core/widgets/message_banner.dart';
import 'package:inmonode/features/catalog/domain/financing_rules.dart';
import 'package:inmonode/features/catalog/domain/lot.dart';
import 'package:inmonode/features/catalog/domain/lot_filter.dart';
import 'package:inmonode/features/catalog/domain/project.dart';
import 'package:inmonode/features/catalog/domain/project_summary.dart';
import 'package:inmonode/features/catalog/presentation/catalog_labels.dart';
import 'package:inmonode/features/catalog/presentation/project_card.dart';
import 'package:inmonode/features/catalog/presentation/project_cover.dart';
import 'package:inmonode/features/catalog/presentation/project_detail_view_model.dart';
import 'package:inmonode/features/quotations/domain/quotable_lot.dart';
import 'package:inmonode/features/quotations/presentation/simulation_page.dart';

/// A project with its financing conditions, stages and lots. The card's data shows while the rest loads.
class ProjectDetailPage extends StatefulWidget {
  final ProjectSummary summary;
  final ProjectDetailViewModel viewModel;

  const ProjectDetailPage({
    super.key,
    required this.summary,
    required this.viewModel,
  });

  static Route<void> route(ProjectSummary summary) {
    final viewModel = getIt<ProjectDetailViewModel>();
    return MaterialPageRoute(
      builder: (_) => ProjectDetailPage(summary: summary, viewModel: viewModel),
    );
  }

  @override
  State<ProjectDetailPage> createState() => _ProjectDetailPageState();
}

class _ProjectDetailPageState extends State<ProjectDetailPage> {
  ProjectEvents? events;
  @override
  void initState() {
    super.initState();
    widget.viewModel.load(widget.summary.id);
    if (getIt.isRegistered<BuyerApi>()) {
      events = ProjectEvents(widget.summary.id, () {
        if (mounted) widget.viewModel.load(widget.summary.id);
      })..connect();
    }
  }

  @override
  void dispose() {
    events?.dispose();
    widget.viewModel.dispose();
    super.dispose();
  }

  Future<void> _simulate(Project project, Lot lot) async {
    await Navigator.of(context)
        .push(SimulationPage.route(QuotableLot.of(project, lot)));
    // Another buyer may have reserved the lot meanwhile.
    if (mounted) widget.viewModel.load(widget.summary.id);
  }

  // The filters read amounts as the buyer types them (`45,000`).
  double? maxPrice;
  double? minArea;
  double? maxArea;
  LotStatus? status;

  LotFilter get filter => LotFilter(
    maxPrice: maxPrice,
    minArea: minArea,
    maxArea: maxArea,
    status: status,
  );

  void _showLot(Project project, Lot lot) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Lote ${lot.code}'),
        content: Text(
          '${Formats.area(lot.area)} · ${Formats.money(lot.price, currency: lot.currency)}\n'
          '${CatalogLabels.lotStatus(lot.status)}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cerrar'),
          ),
          if (lot.isAvailable)
            FilledButton(
              onPressed: () {
                Navigator.pop(context);
                _simulate(project, lot);
              },
              child: const Text('Simular financiamiento'),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final summary = widget.summary;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(summary.name)),
      body: ListenableBuilder(
        listenable: widget.viewModel,
        builder: (context, child) {
          final viewModel = widget.viewModel;
          final project = viewModel.project;
          final filter = this.filter;
          final lots = filter.apply(viewModel.lots);
          return Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: AspectRatio(
                      aspectRatio: 21 / 9,
                      child: ProjectCover(
                        imageUrl:
                            project?.coverImageUrl ?? summary.coverImageUrl,
                        soldOut: summary.soldOut,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (project != null && project.images.isNotEmpty)
                    SizedBox(
                      height: 180,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          for (final url in project.images)
                            Padding(
                              padding: const EdgeInsets.only(right: 12),
                              child: SizedBox(
                                width: 280,
                                child: ProjectCover(
                                  imageUrl: url,
                                  soldOut: false,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  Text(summary.name, style: theme.textTheme.headlineSmall),
                  const SizedBox(height: 4),
                  ProjectLocation(location: summary.location),
                  const SizedBox(height: 16),
                  Text(
                    CatalogLabels.priceRange(summary.priceRange),
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  AvailabilityBar(
                    project: _withLiveAvailability(summary, viewModel.lots),
                  ),
                  if (summary.soldOut) ...[
                    const SizedBox(height: 16),
                    const MessageBanner.info(
                      'Este proyecto está vendido totalmente. Lo mantenemos en el catálogo como referencia.',
                    ),
                  ],
                  const SizedBox(height: 24),
                  if (viewModel.errorMessage != null) ...[
                    MessageBanner.error(viewModel.errorMessage!),
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: FilledButton.tonal(
                        onPressed: viewModel.isLoading
                            ? null
                            : () => viewModel.load(summary.id),
                        child: const Text('Reintentar'),
                      ),
                    ),
                  ] else if (project == null)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else ...[
                    _FinancingRulesSection(rules: project.financingRules),
                    if (project.stages.isNotEmpty) ...[
                      const SizedBox(height: 24),
                      _SectionTitle('Etapas'),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final stage in project.stages)
                            Chip(label: Text(stage)),
                        ],
                      ),
                    ],
                    const SizedBox(height: 24),
                    _SectionTitle(
                      'Lotes',
                      trailing:
                          '${viewModel.availableLots} de ${viewModel.lots.length} disponibles',
                    ),
                    if (viewModel.availableLots > 0)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          'Elige un lote disponible para simular su financiamiento.',
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                    if (viewModel.lots.isEmpty)
                      const Text('Este proyecto aún no tiene lotes publicados.')
                    else ...[
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          SizedBox(
                            width: 200,
                            child: TextField(
                              decoration: const InputDecoration(
                                labelText: 'Precio máximo (S/)',
                                hintText: '45,000',
                              ),
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              onChanged: (v) => setState(
                                () => maxPrice = Formats.parseAmount(v),
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 200,
                            child: TextField(
                              decoration: const InputDecoration(
                                labelText: 'Área desde (m²)',
                                hintText: '120',
                              ),
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              onChanged: (v) => setState(
                                () => minArea = Formats.parseAmount(v),
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 200,
                            child: TextField(
                              decoration: InputDecoration(
                                labelText: 'Área hasta (m²)',
                                hintText: '150',
                                errorText: filter.hasInvertedArea
                                    ? 'No puede ser menor que el área desde.'
                                    : null,
                              ),
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              onChanged: (v) => setState(
                                () => maxArea = Formats.parseAmount(v),
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 200,
                            child: DropdownButtonFormField<LotStatus>(
                              isExpanded: true,
                              initialValue: status,
                              decoration: const InputDecoration(
                                labelText: 'Estado',
                              ),
                              items: [
                                const DropdownMenuItem(
                                  value: null,
                                  child: Text('Todos'),
                                ),
                                for (final state in LotStatus.values.where(
                                  (s) => s != LotStatus.draft,
                                ))
                                  DropdownMenuItem(
                                    value: state,
                                    child: Text(CatalogLabels.lotStatus(state)),
                                  ),
                              ],
                              onChanged: (v) => setState(() => status = v),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      LotMap(
                        lots: viewModel.lots,
                        matching: filter.isActive ? lots.toSet() : null,
                        onSelected: (lot) => _showLot(project, lot),
                      ),
                      if (lots.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 12),
                          child: MessageBanner.info(
                            'No hay lotes en stock con estas características. Cambia los filtros para ver otros lotes.',
                          ),
                        ),
                      Card(
                        margin: EdgeInsets.zero,
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          children: [
                            for (final (index, lot) in lots.indexed) ...[
                              if (index > 0) const Divider(height: 1),
                              LotTile(
                                lot: lot,
                                onSimulate: lot.isAvailable
                                    ? () => _simulate(project, lot)
                                    : null,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final String? trailing;

  const _SectionTitle(this.title, {this.trailing});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(child: Text(title, style: theme.textTheme.titleMedium)),
          if (trailing != null)
            Text(trailing!, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _FinancingRulesSection extends StatelessWidget {
  final FinancingRules rules;

  const _FinancingRulesSection({required this.rules});

  @override
  Widget build(BuildContext context) {
    final facts = [
      ('Cuota inicial mínima', Formats.percent(rules.minDownPaymentPercentage)),
      ('Tasa de interés anual', Formats.rate(rules.annualInterestRate)),
      ('Plazo máximo', '${rules.maxTermMonths} meses'),
      ('Tasa de mora', Formats.rate(rules.lateFeeRate)),
    ];
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SectionTitle('Condiciones de financiamiento'),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final (label, value) in facts)
              SizedBox(
                width: 200,
                child: Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(label, style: theme.textTheme.bodySmall),
                        const SizedBox(height: 4),
                        Text(value, style: theme.textTheme.titleMedium),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// A lot with its code, measures, price and availability. An available lot opens its simulator.
class LotTile extends StatelessWidget {
  final Lot lot;
  final VoidCallback? onSimulate;

  const LotTile({super.key, required this.lot, this.onSimulate});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final front = lot.front;
    final depth = lot.depth;
    final measures = [
      Formats.area(lot.area),
      if (front != null && depth != null)
        '${Formats.meters(front)} × ${Formats.meters(depth)}',
    ];
    final priceAndStatus = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          Formats.money(lot.price, currency: lot.currency),
          style: theme.textTheme.titleSmall,
        ),
        const SizedBox(height: 4),
        LotStatusLabel(status: lot.status),
      ],
    );
    return ListTile(
      title: Text('Lote ${lot.code}'),
      subtitle: Text(measures.join(' · ')),
      onTap: onSimulate,
      trailing: onSimulate == null
          ? priceAndStatus
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                priceAndStatus,
                const SizedBox(width: 8),
                const Tooltip(
                  message: 'Simular financiamiento',
                  child: Icon(Icons.calculate_outlined),
                ),
              ],
            ),
    );
  }
}

class LotStatusLabel extends StatelessWidget {
  final LotStatus status;

  const LotStatusLabel({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final (background, foreground) = switch (status) {
      LotStatus.available => (
        colors.primaryContainer,
        colors.onPrimaryContainer,
      ),
      LotStatus.sold => (colors.errorContainer, colors.onErrorContainer),
      _ => (colors.surfaceContainerHighest, colors.onSurfaceVariant),
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: Text(
          CatalogLabels.lotStatus(status),
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(color: foreground),
        ),
      ),
    );
  }
}

/// The card's figures until the lots load; then the live ones, since separations change them while the
/// buyer looks at the project.
ProjectSummary _withLiveAvailability(ProjectSummary summary, List<Lot> lots) {
  if (lots.isEmpty) return summary;
  final available = lots.where((lot) => lot.isAvailable).length;
  return ProjectSummary(
    id: summary.id,
    name: summary.name,
    location: summary.location,
    coverImageUrl: summary.coverImageUrl,
    priceRange: summary.priceRange,
    totalLots: lots.length,
    availabilityPercentage: available * 100 / lots.length,
    soldOut: summary.soldOut,
  );
}
