import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/providers/auth_providers.dart';

class RegisterCompanyPage extends ConsumerStatefulWidget {
  const RegisterCompanyPage({super.key});

  @override
  ConsumerState<RegisterCompanyPage> createState() =>
      _RegisterCompanyPageState();
}

class _RegisterCompanyPageState extends ConsumerState<RegisterCompanyPage> {
  final _companyName = TextEditingController();
  final _document = TextEditingController();
  final _phone = TextEditingController();
  final _ownerName = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _companyName.dispose();
    _document.dispose();
    _phone.dispose();
    _ownerName.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);

    ref.listen(authControllerProvider, (previous, next) {
      if (next.error != null && next.error != previous?.error) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(next.error!)),
        );
      }
      if (previous?.user?.companyId?.isNotEmpty != true &&
          next.user?.companyId?.isNotEmpty == true) {
        context.go('/dashboard');
      }
    });

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/login'),
        ),
        title: const Text('Cadastro da empresa'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Icon(
                Icons.storefront,
                size: 44,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 12),
              Text(
                'Crie sua conta',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 6),
              const Text(
                'Crie o mercadinho, cadastre produtos e acompanhe o estoque pelo celular.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              Text(
                'Dados do mercadinho',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _companyName,
                decoration: const InputDecoration(
                  labelText: 'Nome do mercadinho',
                  prefixIcon: Icon(Icons.store_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _document,
                decoration: const InputDecoration(labelText: 'CNPJ ou CPF'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _phone,
                decoration: const InputDecoration(labelText: 'Telefone'),
              ),
              const SizedBox(height: 20),
              Text(
                'Seus dados de acesso',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _ownerName,
                decoration: const InputDecoration(labelText: 'Seu nome'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'E-mail'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _password,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Senha'),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: auth.loading
                    ? null
                    : () => ref
                        .read(authControllerProvider.notifier)
                        .registerCompanyOwner(
                          companyName: _companyName.text.trim(),
                          ownerName: _ownerName.text.trim(),
                          email: _email.text.trim(),
                          password: _password.text,
                          document: _document.text.trim(),
                          phone: _phone.text.trim(),
                        ),
                icon: const Icon(Icons.storefront),
                label: Text(auth.loading ? 'Cadastrando...' : 'Criar empresa'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
