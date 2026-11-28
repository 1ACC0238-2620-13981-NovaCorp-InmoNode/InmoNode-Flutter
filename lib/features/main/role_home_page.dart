import 'package:flutter/material.dart';
import 'package:inmonode/features/separations/infrastructure/buyer_api.dart';
import 'package:inmonode/features/separations/presentation/buyer_assets_page.dart';
import 'package:inmonode/features/separations/presentation/buyer_profile_page.dart';
import 'package:inmonode/core/di/dependency_injection.dart';
import 'package:inmonode/features/verifications/presentation/verifications_page.dart';
import 'package:inmonode/features/contracts/application/contract_queue_activity.dart';
import 'package:inmonode/features/contracts/presentation/contracts_page.dart';
import 'package:inmonode/features/contracts/presentation/contracts_view_model.dart';
import 'package:inmonode/features/catalog/presentation/projects_page.dart';
import 'package:inmonode/features/catalog/presentation/projects_view_model.dart';
import 'package:inmonode/features/catalog_admin/presentation/admin_catalog_page.dart';
import 'package:inmonode/features/catalog_admin/presentation/admin_catalog_view_model.dart';
import 'package:inmonode/features/iam/domain/user_role.dart';
import 'package:inmonode/features/iam/presentation/profile_page.dart';
import 'package:inmonode/features/iam/presentation/session_view_model.dart';
import 'package:inmonode/features/main/role_shell.dart';
import 'package:inmonode/features/main/unsupported_role_page.dart';
import 'package:inmonode/features/quotations/presentation/simulator_page.dart';
import 'package:inmonode/features/quotations/presentation/simulator_view_model.dart';

/// Sends each role to its own navigation. Each story replaces its placeholder with its page.
class RoleHomePage extends StatelessWidget {
  final UserRole role;
  final SessionViewModel sessionViewModel;

  const RoleHomePage({
    super.key,
    required this.role,
    required this.sessionViewModel,
  });

  @override
  Widget build(BuildContext context) {
    ShellSection profileWith({List<Widget> actions = const []}) => ShellSection(
      label: 'Perfil',
      icon: Icons.person_outline,
      selectedIcon: Icons.person,
      builder: (_) =>
          ProfilePage(viewModel: sessionViewModel, actions: actions),
    );
    final profile = profileWith();

    return switch (role) {
      UserRole.buyer => RoleShell(
        sections: [
          ShellSection(
            label: 'Proyectos',
            icon: Icons.apartment_outlined,
            selectedIcon: Icons.apartment,
            builder: (_) => ProjectsPage(viewModel: getIt<ProjectsViewModel>()),
          ),
          ShellSection(
            label: 'Simulador',
            icon: Icons.calculate_outlined,
            selectedIcon: Icons.calculate,
            builder: (_) => SimulatorPage(
              createViewModel: () => getIt<SimulatorViewModel>(),
            ),
          ),
          ShellSection(
            label: 'Mis lotes',
            icon: Icons.receipt_long_outlined,
            selectedIcon: Icons.receipt_long,
            builder: (_) => BuyerAssetsPage(api: getIt<BuyerApi>()),
          ),
          // The profile closes the navigation of every role; a buyer corrects their data there (US-19).
          profileWith(actions: const [BuyerDataButton()]),
        ],
      ),
      UserRole.catalogAdmin => RoleShell(
        sections: [
          ShellSection(
            label: 'Catálogo',
            icon: Icons.map_outlined,
            selectedIcon: Icons.map,
            builder: (_) => AdminCatalogPage(
              createViewModel: () => getIt<AdminCatalogViewModel>(),
            ),
          ),
          profile,
        ],
      ),
      UserRole.financeAdmin => RoleShell(
        sections: [
          ShellSection(
            label: 'Verificaciones',
            icon: Icons.fact_check_outlined,
            selectedIcon: Icons.fact_check,
            builder: (_) => VerificationsPage(
              api: getIt<BuyerApi>(),
              onApproved: getIt<ContractQueueActivity>().changed,
            ),
          ),
          ShellSection(
            label: 'Contratos',
            icon: Icons.history_edu_outlined,
            selectedIcon: Icons.history_edu,
            builder: (_) => ContractsPage(
              createViewModel: () => getIt<ContractsViewModel>(),
              activity: getIt<ContractQueueActivity>(),
            ),
          ),
          profile,
        ],
      ),
      UserRole.fieldAgent => UnsupportedRolePage(
        sessionViewModel: sessionViewModel,
      ),
    };
  }
}
