import 'package:flutter/material.dart';
import 'package:inmonode/core/di/dependency_injection.dart';
import 'package:inmonode/core/formatting/formats.dart';
import 'package:inmonode/core/network/api_exception.dart';
import 'package:inmonode/core/widgets/document_actions.dart';
import 'package:inmonode/features/iam/presentation/session_view_model.dart';
import 'package:inmonode/features/quotations/domain/quotation.dart';
import 'package:inmonode/features/separations/application/buyer_activity.dart';
import 'package:inmonode/features/separations/infrastructure/buyer_api.dart';
import 'package:inmonode/features/separations/infrastructure/recent_separations.dart';
import 'package:inmonode/features/separations/presentation/reservation_page.dart';

/// The actions that close a simulation (US-19, Scenario 4): "Separar lote" and the schedule in PDF (US-18).
class QuotationActions extends StatelessWidget {
  final Quotation quotation;
  const QuotationActions({super.key, required this.quotation});

  Future<bool> separate(BuildContext context, BuyerApi api) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Separar lote'),
        content: Text(
          'Solicitar la separación del lote ${quotation.lotCode} con una inicial de '
          '${Formats.money(quotation.initialPayment, currency: quotation.currency)}. '
          'Si sigue disponible, quedará bloqueado a tu nombre por 1 hora para que '
          'adjuntes el comprobante de la inicial.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirmar separación'),
          ),
        ],
      ),
    );
    if (confirmed != true) return false;
    final Map<String, dynamic> result;
    try {
      result = await api.post('lots/${quotation.lotId}/separation-requests', {
        'quotationId': quotation.id,
      }) as Map<String, dynamic>;
    } on ApiException catch (e) {
      final refusal = separationRefusal(e, quotation.lotCode);
      if (refusal == null) rethrow;
      if (!lotIsGone(e)) throw FormatException(refusal);
      if (context.mounted) await _chooseAnotherLot(context, refusal);
      return false;
    }
    final transactionId = result['transactionId'] as String;
    final userId = getIt.isRegistered<SessionViewModel>()
        ? getIt<SessionViewModel>().session?.userId
        : null;
    if (userId != null) {
      await RecentSeparations(userId).remember(
        RecentSeparation(
          transactionId: transactionId,
          lotCode: quotation.lotCode,
          requestedAt: DateTime.tryParse(
            result['requestedAt'] as String? ?? '',
          ),
        ),
      );
    }
    if (getIt.isRegistered<BuyerActivity>()) {
      getIt<BuyerActivity>().changed();
    }
    if (!context.mounted) return true;
    final until = DateTime.tryParse(result['lockExpiresAt'] as String? ?? '');
    if (until != null) {
      showMessage(
        context,
        'Lote ${quotation.lotCode} bloqueado a tu nombre hasta el '
        '${Formats.dateTime(until)}.',
      );
    }
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => ReservationPage(api: api, transactionId: transactionId),
      ),
    );
    return true;
  }

  /// Says why the lot cannot be separated and takes the buyer back to the project, whose page reloads its lots.
  Future<void> _chooseAnotherLot(BuildContext context, String message) async {
    await showDialog<void>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Lote no disponible'),
        content: Text(message),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text('Elegir otro lote'),
          ),
        ],
      ),
    );
    if (context.mounted) await Navigator.maybePop(context);
  }

  @override
  Widget build(BuildContext context) {
    if (!getIt.isRegistered<BuyerApi>()) return const SizedBox.shrink();
    final api = getIt<BuyerApi>();
    return Wrap(
      spacing: 12,
      runSpacing: 8,
      children: [
        AsyncAction(
          label: 'Separar lote',
          primary: true,
          action: () => separate(context, api),
        ),
        AsyncAction(
          label: 'Descargar cronograma en PDF',
          doneMessage: 'Cronograma guardado en PDF.',
          action: () => savePdf(
            api,
            'quotations/${quotation.id}/download',
            'cronograma-${quotation.id}',
          ),
        ),
      ],
    );
  }
}

/// Another buyer took the lot, or it left the catalog: the buyer has to choose another one (US-19, Scenario 2).
bool lotIsGone(ApiException error) =>
    error.code == 'LOT_CONFLICT' || error.code == 'LOT_NOT_FOUND';

/// What the buyer reads when the backend refuses to separate the lot [lotCode], or `null` to show the
/// backend's own message. Its generic "Violación de regla de negocio" never reaches the buyer.
String? separationRefusal(ApiException error, String lotCode) =>
    switch (error.code) {
      'LOT_CONFLICT' =>
        'Otro comprador separó el lote $lotCode hace un momento. '
            'Elige otro lote del proyecto.',
      'LOT_NOT_FOUND' =>
        'El lote $lotCode ya no está publicado. Elige otro lote del proyecto.',
      'QUOTATION_NOT_FOUND' =>
        'Esta simulación ya no es válida. Vuelve a simular el financiamiento '
            'para separar el lote.',
      'BUSINESS_RULE_VIOLATION' =>
        (error.details ?? '').contains('expired')
            ? 'Esta simulación venció. Vuelve a simular el financiamiento '
                  'para separar el lote.'
            : 'No se pudo separar el lote con esta simulación. Vuelve a '
                  'simular el financiamiento.',
      _ => null,
    };
