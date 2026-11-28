import 'package:flutter/material.dart';
import 'package:inmonode/core/widgets/inmonode_logo.dart';
import 'package:inmonode/features/iam/presentation/session_view_model.dart';
import 'package:inmonode/features/iam/presentation/user_role_label.dart';

class ProfilePage extends StatelessWidget {
  final SessionViewModel viewModel;

  /// What the role adds to its profile above signing out, e.g. the buyer's data (US-19).
  final List<Widget> actions;

  const ProfilePage({super.key, required this.viewModel, this.actions = const []});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, child) {
        final session = viewModel.session;
        if (session == null) return const SizedBox.shrink();
        return Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  CircleAvatar(
                    radius: 40,
                    backgroundColor: theme.colorScheme.primaryContainer,
                    child: Text(
                      session.email.substring(0, 1).toUpperCase(),
                      style: theme.textTheme.headlineMedium?.copyWith(
                        color: theme.colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    session.email,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    session.role.label,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 32),
                  for (final action in actions) ...[action, const SizedBox(height: 12)],
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                    onPressed: viewModel.isSigningOut ? null : viewModel.signOut,
                    icon: const Icon(Icons.logout),
                    label: Text(viewModel.isSigningOut ? 'Cerrando sesión…' : 'Cerrar sesión'),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => showLicensePage(
                      context: context,
                      applicationName: 'InmoNode',
                      applicationIcon: const Padding(
                        padding: EdgeInsets.all(8),
                        child: InmoNodeMark(size: 48),
                      ),
                    ),
                    child: const Text('Licencias de software'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
