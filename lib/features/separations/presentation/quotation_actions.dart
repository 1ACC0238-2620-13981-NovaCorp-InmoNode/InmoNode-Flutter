import 'package:flutter/material.dart';
import 'package:inmonode/core/di/dependency_injection.dart';
import 'package:inmonode/core/formatting/formats.dart';
import 'package:inmonode/core/widgets/document_actions.dart';
import 'package:inmonode/features/iam/presentation/session_view_model.dart';
import 'package:inmonode/features/quotations/domain/quotation.dart';
import 'package:inmonode/features/separations/application/buyer_activity.dart';
import 'package:inmonode/features/separations/infrastructure/buyer_api.dart';
import 'package:inmonode/features/separations/infrastructure/recent_separations.dart';
import 'package:inmonode/features/separations/presentation/reservation_page.dart';

class QuotationActions extends StatelessWidget {
  final Quotation quotation;
  const QuotationActions({super.key, required this.quotation});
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
          action: () async {
            final confirmed = await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('Separar lote'),
                content: Text(
                  'Solicitar la separación del lote ${quotation.lotCode} con una inicial de ${Formats.money(quotation.initialPayment, currency: quotation.currency)}. El servidor confirmará el plazo de bloqueo y la disponibilidad.',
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
            final result = await api.post(
              'lots/${quotation.lotId}/separation-requests',
              {'quotationId': quotation.id},
            );
            final transactionId = result['transactionId'] as String;
            final userId = getIt<SessionViewModel>().session?.userId;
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
            if (context.mounted) {
              await Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) =>
                      ReservationPage(api: api, transactionId: transactionId),
                ),
              );
            }
            return true;
          },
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
