import 'package:flutter/material.dart';
import 'package:inmonode/core/widgets/document_actions.dart';
import 'package:inmonode/core/widgets/load_failure.dart';
import 'package:inmonode/features/separations/infrastructure/contract_pages.dart';

/// The issued contract, page after page, with the buyer's preliminary agreement below it (US-22).
///
/// The agreement checkbox stays disabled until the buyer scrolls to the end of the last page (Scenario 2);
/// checking it and confirming registers the agreement (Scenario 1). It closes answering true once registered.
class ContractReadingPage extends StatefulWidget {
  /// Draws the pages; it runs again on retry, since the contract's signed link expires.
  final Future<List<ContractPage>> Function() load;

  /// Registers the agreement with the Web Services.
  final Future<void> Function() onAgree;

  const ContractReadingPage({
    super.key,
    required this.load,
    required this.onAgree,
  });

  @override
  State<ContractReadingPage> createState() => _ContractReadingPageState();
}

class _ContractReadingPageState extends State<ContractReadingPage> {
  late Future<List<ContractPage>> pages = widget.load();
  final scroll = ScrollController();

  /// Once the buyer saw the end, scrolling back up does not disable the agreement again.
  bool readToTheEnd = false;
  bool agreed = false;
  bool sending = false;

  @override
  void initState() {
    super.initState();
    scroll.addListener(checkEnd);
  }

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  /// A contract short enough to fit on the screen is read as soon as it shows.
  void checkEnd() {
    if (readToTheEnd || !mounted || !scroll.hasClients) return;
    final position = scroll.position;
    if (position.hasContentDimensions && position.extentAfter <= 48) {
      setState(() => readToTheEnd = true);
    }
  }

  Future<void> agree() async {
    setState(() => sending = true);
    try {
      await widget.onAgree();
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => sending = false);
      showMessage(context, actionError(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Contrato')),
      body: FutureBuilder<List<ContractPage>>(
        future: pages,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return LoadFailure(
              message: actionError(snapshot.error!),
              onRetry: () => setState(() {
                pages = widget.load();
              }),
            );
          }
          if (!snapshot.hasData) {
            return const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 12),
                  Text('Preparando el contrato…'),
                ],
              ),
            );
          }
          final contract = snapshot.data!;
          WidgetsBinding.instance.addPostFrameCallback((_) => checkEnd());
          return NotificationListener<ScrollMetricsNotification>(
            onNotification: (_) {
              WidgetsBinding.instance.addPostFrameCallback((_) => checkEnd());
              return false;
            },
            child: Scrollbar(
              controller: scroll,
              child: ListView.builder(
                controller: scroll,
                padding: const EdgeInsets.all(16),
                itemCount: contract.length + 1,
                itemBuilder: (context, index) {
                  if (index == contract.length) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Text(
                        'Fin del contrato',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall,
                      ),
                    );
                  }
                  final page = contract[index];
                  return Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 800),
                      child: Card(
                        margin: const EdgeInsets.only(bottom: 16),
                        clipBehavior: Clip.antiAlias,
                        child: AspectRatio(
                          aspectRatio: page.aspectRatio,
                          child: Image(
                            image: page.image,
                            fit: BoxFit.contain,
                            semanticLabel:
                                'Página ${index + 1} de ${contract.length}',
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          );
        },
      ),
      bottomNavigationBar: Material(
        elevation: 8,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                CheckboxListTile(
                  value: agreed,
                  controlAffinity: ListTileControlAffinity.leading,
                  onChanged: readToTheEnd && !sending
                      ? (value) => setState(() => agreed = value ?? false)
                      : null,
                  title: const Text(
                    'Leí el contrato completo y acepto sus términos preliminares.',
                  ),
                  subtitle: readToTheEnd
                      ? null
                      : const Text(
                          'Recorre el contrato hasta la última página para habilitar la conformidad.',
                        ),
                ),
                FilledButton(
                  onPressed: agreed && !sending ? agree : null,
                  child: Text(
                    sending ? 'Registrando…' : 'Registrar conformidad',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
