import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/providers/auth_providers.dart';
import '../../../shared/providers/company_providers.dart';
import '../../../shared/providers/user_providers.dart';
import '../../../shared/widgets/async_value_view.dart';
import '../../../shared/widgets/ui_components.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final company = ref.watch(currentCompanyProvider);
    final users = ref.watch(companyUsersProvider);
    final userDisplay = ref.watch(
      authControllerProvider.select(
        (state) => (state.user?.name, state.user?.role),
      ),
    );

    final horizontalPadding =
        MediaQuery.sizeOf(context).width < 600 ? 16.0 : 24.0;
    return PageContent(
      maxWidth: 900,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          horizontalPadding,
          20,
          horizontalPadding,
          40,
        ),
        children: [
          Text('Configurações', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          AsyncValueView(
            value: company,
            onRetry: () async {
              final _ = await ref.refresh(currentCompanyProvider.future);
            },
            data: (data) {
              if (data == null) {
                return const Text('Empresa não vinculada ao usuário.');
              }
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        data.name,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Text('Documento: ${data.document ?? '-'}'),
                      Text('Telefone: ${data.phone ?? '-'}'),
                      Text('Cidade: ${data.city ?? '-'}'),
                      Text('Plano atual: ${data.plan}'),
                      Text('Status: ${data.active ? 'ativo' : 'inativo'}'),
                      Text(
                        'Estoque negativo: ${data.allowNegativeStock ? 'permitido' : 'bloqueado'}',
                      ),
                      Text(
                        'Estoque mínimo padrão: ${data.defaultMinStock}',
                      ),
                      Text(
                        'Modo demonstração: ${data.demoMode ? 'ativo' : 'inativo'}',
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: const Icon(Icons.person_outline),
              title: Text(userDisplay.$1 ?? 'Usuário'),
              subtitle: Text('Perfil: ${userDisplay.$2 ?? '-'}'),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Usuários da empresa',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          AsyncValueView(
            value: users,
            onRetry: () async {
              final _ = await ref.refresh(companyUsersProvider.future);
            },
            data: (items) => Column(
              children: [
                for (final item in items)
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.badge_outlined),
                      title: Text(
                        item.name.isEmpty ? item.email : item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        item.email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: Text(item.role),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
