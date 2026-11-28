import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:inmonode/core/di/dependency_injection.dart';
import 'package:inmonode/core/network/api_exception.dart';
import 'package:inmonode/core/widgets/document_actions.dart';
import 'package:inmonode/core/widgets/reading_list.dart';
import 'package:inmonode/features/separations/infrastructure/buyer_api.dart';
import 'package:inmonode/features/separations/presentation/buyer_profile_form.dart';

/// Opens [BuyerProfilePage] from the buyer's profile.
class BuyerDataButton extends StatelessWidget {
  const BuyerDataButton({super.key});

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
    onPressed: () => Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => BuyerProfilePage(api: getIt<BuyerApi>()),
      ),
    ),
    icon: const Icon(Icons.badge_outlined),
    label: const Text('Datos de comprador'),
  );
}

/// The buyer's document, name, phone and photo of the document (US-19, Scenario 3), opened from the profile
/// to correct them without separating a lot. The next separation, the back office and the contract read
/// them from here.
class BuyerProfilePage extends StatefulWidget {
  final BuyerApi api;
  final Future<XFile?> Function() pickFile;
  final Future<bool> Function(String url) openLink;

  const BuyerProfilePage({
    super.key,
    required this.api,
    this.pickFile = pickIdentityPhoto,
    this.openLink = openDocument,
  });

  @override
  State<BuyerProfilePage> createState() => _BuyerProfilePageState();
}

class _BuyerProfilePageState extends State<BuyerProfilePage> {
  final buyerData = GlobalKey<BuyerProfileFormState>();
  late Future<Map<String, dynamic>?> profile = loadBuyerProfile(widget.api);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Datos de comprador')),
      body: FutureBuilder<Map<String, dynamic>?>(
        future: profile,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            final error = snapshot.error;
            return ReadingList(
              children: [
                Text(
                  error is ApiException
                      ? error.message
                      : 'No se pudieron cargar tus datos de comprador.',
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: OutlinedButton(
                    onPressed: () => setState(() {
                      profile = loadBuyerProfile(widget.api);
                    }),
                    child: const Text('Reintentar'),
                  ),
                ),
              ],
            );
          }
          final registered = snapshot.data;
          return ReadingList(
            children: [
              Text(
                registered == null
                    ? 'Aún no registras tus datos. Te los pediremos en tu primera '
                          'separación, o puedes registrarlos ahora con una foto de tu '
                          'documento de identidad.'
                    : 'Son los datos con los que separas tus lotes. Finanzas los compara '
                          'con la foto de tu documento y tu contrato te nombra con ellos.',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              BuyerProfileForm(
                key: buyerData,
                api: widget.api,
                profile: registered,
                pickFile: widget.pickFile,
                openLink: widget.openLink,
              ),
              const SizedBox(height: 32),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: AsyncAction(
                  label: 'Guardar datos',
                  primary: true,
                  doneMessage: 'Tus datos de comprador quedaron guardados.',
                  action: () => buyerData.currentState!.save(),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
