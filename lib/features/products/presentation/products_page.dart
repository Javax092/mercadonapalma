import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/formatters.dart';
import '../../../shared/models/product.dart';
import '../../../shared/providers/auth_providers.dart';
import '../../../shared/providers/product_providers.dart';
import '../../../shared/widgets/async_value_view.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/ui_components.dart';

class ProductsPage extends ConsumerStatefulWidget {
  const ProductsPage({super.key});

  @override
  ConsumerState<ProductsPage> createState() => _ProductsPageState();
}

class _ProductsPageState extends ConsumerState<ProductsPage> {
  Timer? _searchDebounce;

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      if (!mounted) return;
      ref.read(productSearchProvider.notifier).state = value;
    });
  }

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(productsProvider);
    final canManage = ref.watch(
      authControllerProvider.select(
        (state) => state.user?.canManageProducts == true,
      ),
    );
    final filter = ref.watch(productStockFilterProvider);
    final mobile = MediaQuery.sizeOf(context).width < 600;
    final horizontalPadding = mobile ? 16.0 : 24.0;

    return PageContent(
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              horizontalPadding,
              mobile ? 20 : 26,
              horizontalPadding,
              16,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ResponsivePageHeader(
                  eyebrow: 'Catálogo e preços',
                  title: 'Produtos',
                  subtitle:
                      'Consulte saldos, margens e tome ações sem sair da lista.',
                  actions: [
                    PrimaryActionButton(
                      onPressed:
                          canManage ? () => context.go('/products/new') : null,
                      icon: Icons.add,
                      label: 'Cadastrar produto',
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          decoration: const InputDecoration(
                            hintText: 'Buscar por nome ou código de barras',
                            prefixIcon: Icon(Icons.search_rounded),
                            suffixIcon: Icon(Icons.qr_code_scanner_rounded),
                            fillColor: Color(0xfff8faf9),
                          ),
                          onChanged: _onSearchChanged,
                        ),
                        const SizedBox(height: 12),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: SegmentedButton<ProductStockFilter>(
                            showSelectedIcon: false,
                            segments: const [
                              ButtonSegment(
                                value: ProductStockFilter.all,
                                label: Text('Todos'),
                              ),
                              ButtonSegment(
                                value: ProductStockFilter.lowStock,
                                label: Text('Baixo estoque'),
                                icon: Icon(Icons.warning_amber_rounded),
                              ),
                              ButtonSegment(
                                value: ProductStockFilter.outOfStock,
                                label: Text('Sem estoque'),
                                icon: Icon(Icons.remove_shopping_cart_outlined),
                              ),
                              ButtonSegment(
                                value: ProductStockFilter.active,
                                label: Text('Ativos'),
                                icon: Icon(Icons.check_circle_outline),
                              ),
                            ],
                            selected: {filter},
                            onSelectionChanged: (value) => ref
                                .read(productStockFilterProvider.notifier)
                                .state = value.first,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: AsyncValueView(
              value: products,
              onRetry: () async {
                final _ = await ref.refresh(productsProvider.future);
              },
              data: (items) {
                if (items.isEmpty) {
                  return EmptyState(
                    icon: Icons.inventory_2_outlined,
                    title: filter == ProductStockFilter.all
                        ? 'Nenhum produto cadastrado ainda'
                        : 'Nenhum produto neste filtro',
                    message: filter == ProductStockFilter.all
                        ? 'Comece cadastrando os produtos mais vendidos do seu mercadinho.'
                        : 'Tente outro filtro ou faça uma nova busca.',
                    actionLabel: canManage && filter == ProductStockFilter.all
                        ? 'Cadastrar primeiro produto'
                        : null,
                    onAction: canManage && filter == ProductStockFilter.all
                        ? () => context.go('/products/new')
                        : null,
                  );
                }
                return LayoutBuilder(
                  builder: (context, constraints) =>
                      constraints.maxWidth >= 1280
                          ? _ProductsTable(items: items, canManage: canManage)
                          : _ProductsCards(items: items, canManage: canManage),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

StockStatus _status(Product product) => product.isOutOfStock
    ? (product.active ? StockStatus.empty : StockStatus.inactive)
    : !product.active
        ? StockStatus.inactive
        : product.isLowStock
            ? StockStatus.low
            : StockStatus.ok;

double? _margin(Product product) {
  if (product.salePrice <= 0 || product.costPrice < 0) return null;
  return ((product.salePrice - product.costPrice) / product.salePrice) * 100;
}

class _ProductsTable extends StatelessWidget {
  const _ProductsTable({required this.items, required this.canManage});
  final List<Product> items;
  final bool canManage;

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 40),
        children: [
          AppDataTable(
            header: const _ProductTableHeader(),
            rows: [
              for (final product in items)
                _ProductTableRow(product: product, canManage: canManage),
            ],
          ),
        ],
      );
}

class _ProductTableHeader extends StatelessWidget {
  const _ProductTableHeader();

  @override
  Widget build(BuildContext context) => Container(
        color: const Color(0xfff8faf9),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
        child: const Row(
          children: [
            Expanded(flex: 3, child: Text('PRODUTO')),
            Expanded(flex: 2, child: Text('ESTOQUE ATUAL')),
            Expanded(flex: 2, child: Text('ESTOQUE MÍNIMO')),
            Expanded(flex: 2, child: Text('PREÇO / CUSTO')),
            Expanded(flex: 1, child: Text('MARGEM')),
            Expanded(flex: 2, child: Text('STATUS')),
            SizedBox(width: 192, child: Text('AÇÕES RÁPIDAS')),
          ],
        ),
      );
}

class _ProductTableRow extends StatelessWidget {
  const _ProductTableRow({required this.product, required this.canManage});
  final Product product;
  final bool canManage;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        child: Row(
          children: [
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    product.category?.isNotEmpty == true
                        ? product.category!
                        : 'Sem categoria',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 2,
              child: Text(
                '${product.currentStock} ${product.unit}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            Expanded(
              flex: 2,
              child: Text('${product.minStock} ${product.unit}'),
            ),
            Expanded(
              flex: 2,
              child: Text(
                '${currencyFormatter.format(product.salePrice)}\n${currencyFormatter.format(product.costPrice)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            Expanded(
              child: Text(
                _margin(product) == null
                    ? '—'
                    : '${_margin(product)!.toStringAsFixed(1)}%',
                style: TextStyle(
                  color: (_margin(product) ?? 0) > 0
                      ? const Color(0xff157347)
                      : Theme.of(context).colorScheme.error,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Expanded(
              flex: 2,
              child: Align(
                alignment: Alignment.centerLeft,
                child: StatusBadge(status: _status(product)),
              ),
            ),
            SizedBox(
              width: 192,
              child: _ProductActions(product: product, canManage: canManage),
            ),
          ],
        ),
      );
}

class _ProductsCards extends StatelessWidget {
  const _ProductsCards({required this.items, required this.canManage});
  final List<Product> items;
  final bool canManage;

  @override
  Widget build(BuildContext context) {
    final mobile = MediaQuery.sizeOf(context).width < 600;
    return ListView.separated(
      padding: EdgeInsets.fromLTRB(mobile ? 16 : 24, 0, mobile ? 16 : 24, 40),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final product = items[index];
        return Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: EdgeInsets.all(mobile ? 14 : 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(
                        Icons.inventory_2_outlined,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            product.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            product.category?.isNotEmpty == true
                                ? product.category!
                                : 'Sem categoria',
                            style: Theme.of(context).textTheme.bodySmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    StatusBadge(status: _status(product)),
                  ],
                ),
                if (_margin(product) != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xfff5f8f6),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.trending_up_rounded, size: 17),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            'Margem estimada: ${_margin(product)!.toStringAsFixed(1)}%',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _Detail(
                        label: 'Estoque atual',
                        value: '${product.currentStock} ${product.unit}',
                      ),
                    ),
                    Expanded(
                      child: _Detail(
                        label: 'Estoque mínimo',
                        value: '${product.minStock} ${product.unit}',
                      ),
                    ),
                    Expanded(
                      child: _Detail(
                        label: 'Preço',
                        value: currencyFormatter.format(product.salePrice),
                      ),
                    ),
                  ],
                ),
                const Divider(height: 24),
                Align(
                  alignment: Alignment.centerRight,
                  child: _ProductActions(
                    product: product,
                    canManage: canManage,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Detail extends StatelessWidget {
  const _Detail({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 3),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ],
      );
}

class _ProductActions extends StatelessWidget {
  const _ProductActions({required this.product, required this.canManage});
  final Product product;
  final bool canManage;

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: 4,
        runSpacing: 4,
        children: [
          IconButton.filledTonal(
            tooltip: 'Registrar entrada',
            onPressed: product.active
                ? () => context.go('/stock?product=${product.id}&type=entrada')
                : null,
            icon: const Icon(Icons.add_circle_outline),
          ),
          IconButton.filledTonal(
            tooltip: 'Registrar saída',
            onPressed: product.isOutOfStock || !product.active
                ? null
                : () => context.go('/stock?product=${product.id}&type=saida'),
            icon: const Icon(Icons.remove_circle_outline),
          ),
          IconButton.filledTonal(
            tooltip: 'Editar produto',
            onPressed:
                canManage ? () => context.go('/products/${product.id}') : null,
            icon: const Icon(Icons.edit_outlined),
          ),
        ],
      );
}
