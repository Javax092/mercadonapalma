import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/auth_providers.dart';
import '../providers/company_providers.dart';
import '../providers/product_providers.dart';

class AppShell extends ConsumerWidget {
  const AppShell({required this.child, super.key});

  final Widget child;

  static const _routes = [
    (
      '/dashboard',
      Icons.grid_view_rounded,
      Icons.grid_view_outlined,
      'Dashboard'
    ),
    ('/products', Icons.inventory_2, Icons.inventory_2_outlined, 'Produtos'),
    (
      '/stock',
      Icons.swap_vert_circle,
      Icons.swap_vert_circle_outlined,
      'Estoque'
    ),
    ('/reports', Icons.bar_chart, Icons.bar_chart_outlined, 'Relatórios'),
    ('/settings', Icons.settings, Icons.settings_outlined, 'Configurações'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final location = GoRouterState.of(context).uri.path;
    final selectedIndex = _routes.indexWhere(
      (route) => location.startsWith(route.$1),
    );
    final auth = ref.watch(authControllerProvider);
    final company = ref.watch(currentCompanyProvider).valueOrNull;
    final companyName = company?.name ??
        (auth.user?.isDemo == true ? 'Mercadinho São José' : 'Meu mercado');

    return LayoutBuilder(
      builder: (context, constraints) {
        final desktop = constraints.maxWidth >= 1100;
        return Scaffold(
          appBar: desktop
              ? null
              : AppBar(
                  toolbarHeight: 64,
                  titleSpacing: 16,
                  title: const _Brand(compact: true),
                  actions: [
                    PopupMenuButton<String>(
                      tooltip: 'Ações rápidas',
                      icon: const Icon(Icons.add_circle_outline_rounded),
                      onSelected: (value) => context.go(value),
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                          value: '/stock?type=entrada',
                          child: Text('Registrar entrada'),
                        ),
                        PopupMenuItem(
                          value: '/stock?type=saida',
                          child: Text('Registrar saída'),
                        ),
                        PopupMenuItem(
                          value: '/products/new',
                          child: Text('Cadastrar produto'),
                        ),
                      ],
                    ),
                    const SizedBox(width: 6),
                  ],
                ),
          body: Row(
            children: [
              if (desktop)
                _DesktopNavigation(
                  selectedIndex: selectedIndex < 0 ? 0 : selectedIndex,
                  onSelected: (index) => context.go(_routes[index].$1),
                  onLogout: () =>
                      ref.read(authControllerProvider.notifier).logout(),
                ),
              Expanded(
                child: Column(
                  children: [
                    if (auth.user?.isDemo == true) const _DemoBanner(),
                    if (desktop)
                      _TopHeader(
                        companyName: companyName,
                        isDemo: auth.user?.isDemo == true,
                        onSearch: (query) {
                          ref.read(productSearchProvider.notifier).state =
                              query;
                          context.go('/products');
                        },
                      ),
                    Expanded(child: child),
                  ],
                ),
              ),
            ],
          ),
          bottomNavigationBar: desktop
              ? null
              : NavigationBar(
                  height: 68,
                  labelBehavior:
                      NavigationDestinationLabelBehavior.onlyShowSelected,
                  selectedIndex: selectedIndex < 0 ? 0 : selectedIndex,
                  onDestinationSelected: (index) =>
                      context.go(_routes[index].$1),
                  destinations: [
                    for (final route in _routes)
                      NavigationDestination(
                        selectedIcon: Icon(route.$2),
                        icon: Icon(route.$3),
                        label: route.$4,
                      ),
                  ],
                ),
        );
      },
    );
  }
}

class _DesktopNavigation extends StatelessWidget {
  const _DesktopNavigation({
    required this.selectedIndex,
    required this.onSelected,
    required this.onLogout,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) => Container(
        width: 248,
        decoration: const BoxDecoration(
          color: Color(0xff102b20),
          border: Border(right: BorderSide(color: Color(0xff214034))),
        ),
        padding: const EdgeInsets.fromLTRB(16, 22, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: _Brand(),
            ),
            const SizedBox(height: 28),
            const Padding(
              padding: EdgeInsets.fromLTRB(12, 0, 12, 10),
              child: Text(
                'GESTÃO DO MERCADO',
                style: TextStyle(
                  color: Color(0xff91a89e),
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1,
                ),
              ),
            ),
            for (var index = 0; index < AppShell._routes.length; index++)
              Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: _NavigationItem(
                  icon: selectedIndex == index
                      ? AppShell._routes[index].$2
                      : AppShell._routes[index].$3,
                  label: AppShell._routes[index].$4,
                  selected: selectedIndex == index,
                  onTap: () => onSelected(index),
                ),
              ),
            const Spacer(),
            const Divider(color: Color(0xff29463b)),
            const Padding(
              padding: EdgeInsets.fromLTRB(12, 10, 12, 5),
              child: Text(
                'Mercado na Palma',
                style: TextStyle(
                  color: Color(0xff91a89e),
                  fontSize: 11,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: onLogout,
              icon: const Icon(Icons.logout_rounded, size: 19),
              label: const Text('Sair da conta'),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xffc7d6d0),
                alignment: Alignment.centerLeft,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              ),
            ),
          ],
        ),
      );
}

class _NavigationItem extends StatelessWidget {
  const _NavigationItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? const Color(0xff245b45) : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            children: [
              Icon(
                icon,
                size: 21,
                color: selected ? Colors.white : const Color(0xffa9bdb5),
              ),
              const SizedBox(width: 12),
              Text(
                label,
                style: TextStyle(
                  color: selected ? Colors.white : const Color(0xffc7d6d0),
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand({this.compact = false});
  final bool compact;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: compact ? 34 : 38,
            height: compact ? 34 : 38,
            decoration: BoxDecoration(
              color: compact
                  ? Theme.of(context).colorScheme.primary
                  : const Color(0xff3bb47b),
              borderRadius: BorderRadius.circular(11),
            ),
            child: const Icon(Icons.storefront_rounded, color: Colors.white),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              compact ? 'Mercado na Palma' : 'Mercado na\nPalma da Mão',
              maxLines: compact ? 1 : 2,
              style: TextStyle(
                height: 1.1,
                fontSize: compact ? 17 : 16,
                fontWeight: FontWeight.w800,
                color: compact ? const Color(0xff17231e) : Colors.white,
              ),
            ),
          ),
        ],
      );
}

class _TopHeader extends StatefulWidget {
  const _TopHeader({
    required this.companyName,
    required this.isDemo,
    required this.onSearch,
  });

  final String companyName;
  final bool isDemo;
  final ValueChanged<String> onSearch;

  @override
  State<_TopHeader> createState() => _TopHeaderState();
}

class _TopHeaderState extends State<_TopHeader> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Container(
        height: 76,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(bottom: BorderSide(color: Color(0xffe1e8e4))),
        ),
        child: Row(
          children: [
            Expanded(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: TextField(
                  controller: _search,
                  textInputAction: TextInputAction.search,
                  onSubmitted: widget.onSearch,
                  decoration: InputDecoration(
                    hintText: 'Buscar produto ou código de barras...',
                    prefixIcon: const Icon(Icons.search_rounded, size: 21),
                    suffixIcon: IconButton(
                      tooltip: 'Buscar',
                      onPressed: () => widget.onSearch(_search.text),
                      icon: const Icon(Icons.arrow_forward_rounded, size: 19),
                    ),
                    fillColor: const Color(0xfff5f7f6),
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 24),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: (widget.isDemo
                        ? const Color(0xffa45a00)
                        : const Color(0xff157347))
                    .withValues(alpha: .08),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Row(
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: widget.isDemo
                          ? const Color(0xffd38318)
                          : const Color(0xff20a464),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Text(
                    widget.isDemo ? 'Demonstração' : 'Ambiente online',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            SizedBox(
              width: 150,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    widget.companyName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const Text(
                    'Gestão de estoque',
                    style: TextStyle(fontSize: 11, color: Color(0xff6c7a74)),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            PopupMenuButton<String>(
              tooltip: 'Ações rápidas',
              onSelected: (value) => context.go(value),
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: '/stock?type=entrada',
                  child: ListTile(
                    leading: Icon(Icons.add_circle_outline),
                    title: Text('Registrar entrada'),
                  ),
                ),
                PopupMenuItem(
                  value: '/stock?type=saida',
                  child: ListTile(
                    leading: Icon(Icons.remove_circle_outline),
                    title: Text('Registrar saída'),
                  ),
                ),
                PopupMenuItem(
                  value: '/products/new',
                  child: ListTile(
                    leading: Icon(Icons.add_box_outlined),
                    title: Text('Cadastrar produto'),
                  ),
                ),
              ],
              child: Container(
                height: 42,
                padding: const EdgeInsets.symmetric(horizontal: 13),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.bolt_rounded, color: Colors.white, size: 19),
                    SizedBox(width: 7),
                    Text(
                      'Ações rápidas',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
}

class _DemoBanner extends StatelessWidget {
  const _DemoBanner();

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        color: const Color(0xfffff7e5),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.science_outlined, size: 16, color: Color(0xff8b5e00)),
            SizedBox(width: 7),
            Flexible(
              child: Text(
                'Ambiente de Demonstração — Mercadinho São José',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xff6e4b00),
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      );
}
