import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:inmonode/core/formatting/formats.dart';
import 'package:inmonode/core/widgets/document_actions.dart';
import 'package:inmonode/core/widgets/reading_list.dart';
import 'package:inmonode/features/quotations/domain/quotation.dart';
import 'package:inmonode/features/separations/infrastructure/buyer_api.dart';
import 'package:inmonode/features/separations/presentation/buyer_profile_form.dart';

/// The last step before the lot is held (US-19, Scenario 3): what the separation asks for, and the
/// buyer's document, full name, phone and a photo of the document. The first time they are typed and the
/// photo is attached; on the next separations they come filled in, and the buyer only checks them.
///
/// Goes back with true once the data are saved, so the separation can be requested.
class SeparationRequestPage extends StatefulWidget {
  final BuyerApi api;
  final Quotation quotation;

  /// What [loadBuyerProfile] answered: null on the buyer's first separation.
  final Map<String, dynamic>? profile;

  /// Asks the buyer for the photo; null when they close the picker.
  final Future<XFile?> Function() pickFile;

  /// Opens the photo already registered in the browser or the device's viewer.
  final Future<bool> Function(String url) openLink;

  const SeparationRequestPage({
    super.key,
    required this.api,
    required this.quotation,
    this.profile,
    this.pickFile = pickIdentityPhoto,
    this.openLink = openDocument,
  });

  @override
  State<SeparationRequestPage> createState() => _SeparationRequestPageState();
}

class _SeparationRequestPageState extends State<SeparationRequestPage> {
  final buyerData = GlobalKey<BuyerProfileFormState>();

  /// Saves the data when they are new or changed, and goes back with true.
  Future<bool> confirm() async {
    if (!await buyerData.currentState!.save()) return false;
    if (mounted) Navigator.pop(context, true);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final quotation = widget.quotation;
    return Scaffold(
      appBar: AppBar(title: Text('Separar lote ${quotation.lotCode}')),
      body: ReadingList(
        children: [
          Text(
            'Solicitar la separación del lote ${quotation.lotCode} con una inicial de '
            '${Formats.money(quotation.initialPayment, currency: quotation.currency)}. '
            'Si sigue disponible, quedará bloqueado a tu nombre por 1 hora para que '
            'adjuntes el comprobante de la inicial.',
          ),
          const SizedBox(height: 24),
          Text('Tus datos de comprador', style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            widget.profile == null
                ? 'Es tu primera separación: registra tus datos y una foto de tu '
                      'documento de identidad. Los usaremos en tus próximas separaciones.'
                : 'Son los datos de tu separación anterior. Revísalos y corrígelos si '
                      'cambiaron.',
          ),
          const SizedBox(height: 16),
          BuyerProfileForm(
            key: buyerData,
            api: widget.api,
            profile: widget.profile,
            pickFile: widget.pickFile,
            openLink: widget.openLink,
          ),
          const SizedBox(height: 32),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: AsyncAction(
              label: 'Confirmar separación',
              primary: true,
              action: confirm,
            ),
          ),
        ],
      ),
    );
  }
}
