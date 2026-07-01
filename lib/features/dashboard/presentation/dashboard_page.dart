import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/formatters.dart';
import '../../../shared/models/product.dart';
import '../../../shared/models/stock_movement.dart';
import '../../../shared/providers/auth_providers.dart';
import '../../../shared/providers/dashboard_providers.dart';
import '../../../shared/providers/product_providers.dart';
import '../../../shared/providers/stock_providers.dart';
import '../../../shared/widgets/async_value_view.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/ui_components.dart';

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(dashboardSummaryProvider);
    final movements = ref.watch(recentMovementsProvider);
    final lowStock = ref.watch(lowStockProductsProvider);
    final products = ref.watch(activeProductsProvider);
    final isDemo = ref.watch(
      authControllerProvider.select((state) => state.user?.isDemo == true),
    );
    final mobile = MediaQuery.sizeOf(context).width < 600;

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(dashboardSummaryProvider);
        ref.invalidate(recentMovementsProvider);
        ref.invalidate(lowStockProductsProvider);
        ref.invalidate(activeProductsProvider);
      },
      child: PageContent(
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            mobile ? 16 : 24,
            mobile ? 20 : 26,
            mobile ? 16 : 24,
            44,
          ),
          children: [
            ResponsivePageHeader(
              eyebrow: 'Visão operacional',
              title:
                  isDemo ? 'Bom dia, Mercadinho São José' : 'Resumo do mercado',
              subtitle:
                  'Prioridades e movimentações que pedem sua atenção hoje.',
              actions: [
                ActionButton(
                  onPressed: () => context.go('/products/new'),
                  icon: Icons.add_box_outlined,
                  label: 'Cadastrar produto',
                  style: ActionButtonStyle.secondary,
                ),
                ActionButton(
                  onPressed: () => context.go('/stock'),
                  icon: Icons.swap_vert_rounded,
                  label: 'Registrar movimentação',
                ),
              ],
            ),
            const SizedBox(height: 24),
            AsyncValueView(
              value: summary,
              onRetry: () async {
                final _ = await ref.refresh(dashboardSummaryProvider.future);
              },
              data: (data) => _MetricGrid(
                cards: [
                  MetricCard(
                    title: 'Produtos cadastrados',
                    value: data.totalProducts.toString(),
                    icon: Icons.inventory_2_outlined,
                    trend: '${data.movementsToday} registros hoje',
                    description: 'Itens ativos sob controle',
                  ),
                  MetricCard(
                    title: 'Produtos críticos',
                    value: data.lowStockProducts.toString(),
                    icon: Icons.warning_amber_rounded,
                    trend: data.lowStockProducts == 0
                        ? 'Tudo em dia'
                        : 'Requer ação',
                    description: 'No mínimo ou abaixo dele',
                    emphasis: data.lowStockProducts > 0,
                    color: const Color(0xffa45a00),
                  ),
                  MetricCard(
                    title: 'Sem estoque',
                    value: data.outOfStockProducts.toString(),
                    icon: Icons.remove_shopping_cart_outlined,
                    trend: data.outOfStockProducts == 0
                        ? 'Sem rupturas'
                        : 'Venda em risco',
                    description: 'Itens indisponíveis para venda',
                    emphasis: data.outOfStockProducts > 0,
                  ),
                  MetricCard(
                    title: 'Valor estimado do estoque',
                    value: currencyFormatter.format(data.estimatedStockValue),
                    icon: Icons.account_balance_wallet_outlined,
                    trend: 'A preço de custo',
                    description: 'Capital estimado armazenado',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            const SectionHeader(
              title: 'Ações recomendadas de hoje',
              subtitle: 'Comece pelo que pode impactar suas vendas.',
            ),
            const SizedBox(height: 12),
            AsyncValueView(
              value: lowStock,
              onRetry: () async {
                final _ = await ref.refresh(lowStockProductsProvider.future);
              },
              data: (items) => _RecommendedActions(products: items),
            ),
            const SizedBox(height: 28),
            SectionHeader(
              title: 'Saúde do estoque',
              subtitle:
                  'Indicadores rápidos para apoiar suas decisões de compra.',
              action: TextButton(
                onPressed: () => context.go('/reports'),
                child: const Text('Ver relatórios'),
              ),
            ),
            const SizedBox(height: 12),
            AsyncValueView(
              value: products,
              onRetry: () async {
                final _ = await ref.refresh(activeProductsProvider.future);
              },
              data: (allProducts) => AsyncValueView(
                value: movements,
                onRetry: () async {
                  final _ = await ref.refresh(recentMovementsProvider.future);
                },
                data: (items) => _OperationalGrid(
                  products: allProducts,
                  movements: items,
                ),
              ),
            ),
            const SizedBox(height: 28),
            SectionHeader(
              title: 'Movimentações recentes',
              subtitle:
                  'Até 20 registros recentes; não representa o histórico completo.',
              action: TextButton(
                onPressed: () => context.go('/stock'),
                child: const Text('Ver histórico'),
              ),
            ),
            const SizedBox(height: 12),
            AsyncValueView(
              value: movements,
              onRetry: () async {
                final _ = await ref.refresh(recentMovementsProvider.future);
              },
              data: (items) => _RecentMovements(items: items),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricGrid extends StatelessWidget {
  const _MetricGrid({required this.cards});
  final List<Widget> cards;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth >= 1100
              ? 4
              : constraints.maxWidth >= 620
                  ? 2
                  : 1;
          return GridView.count(
            crossAxisCount: columns,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: columns == 1
                ? 1.45
                : columns == 2
                    ? 1.3
                    : 1.2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: cards,
          );
        },
      );
}

class _RecommendedActions extends StatelessWidget {
  const _RecommendedActions({required this.products});
  final List<Product> products;

  @override
  Widget build(BuildContext context) {
    if (products.isEmpty) {
      return const AlertCard(
        title: 'Estoque em dia',
        message: 'Nenhum produto está abaixo do estoque mínimo neste momento.',
        icon: Icons.verified_outlined,
        tone: AlertTone.success,
      );
    }
    final sorted = [...products]..sort((a, b) {
        if (a.isOutOfStock != b.isOutOfStock) return a.isOutOfStock ? -1 : 1;
        return a.currentStock.compareTo(b.currentStock);
      });
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            AlertCard(
              title:
                  '${products.length} ${products.length == 1 ? 'item precisa' : 'itens precisam'} de compra',
              message:
                  'Priorize os produtos zerados e depois os que estão abaixo do mínimo.',
              icon: Icons.shopping_cart_checkout_rounded,
              tone: products.any((item) => item.isOutOfStock)
                  ? AlertTone.danger
                  : AlertTone.warning,
            ),
            const SizedBox(height: 10),
            for (final product in sorted.take(5)) ...[
              if (product != sorted.first) const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 11),
                child: Row(
                  children: [
                    Container(
                      width: 4,
                      height: 40,
                      decoration: BoxDecoration(
                        color: product.isOutOfStock
                            ? const Color(0xffc13c35)
                            : const Color(0xffd38318),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            product.name,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Atual: ${product.currentStock} ${product.unit}  •  Mínimo: ${product.minStock} ${product.unit}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    if (MediaQuery.sizeOf(context).width < 620)
                      IconButton.filledTonal(
                        tooltip: 'Registrar entrada',
                        onPressed: () => context
                            .go('/stock?product=${product.id}&type=entrada'),
                        icon: const Icon(Icons.add_circle_outline),
                      )
                    else
                      ActionButton(
                        label: 'Registrar entrada',
                        icon: Icons.add_circle_outline,
                        compact: true,
                        style: ActionButtonStyle.secondary,
                        onPressed: () => context
                            .go('/stock?product=${product.id}&type=entrada'),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _OperationalGrid extends StatelessWidget {
  const _OperationalGrid({required this.products, required this.movements});
  final List<Product> products;
  final List<StockMovement> movements;

  @override
  Widget build(BuildContext context) {
    final movedIds = movements.map((item) => item.productId).toSet();
    final withoutRecentMovement =
        products.where((item) => !movedIds.contains(item.id)).toList();
    final idleValue = withoutRecentMovement.fold<double>(
      0,
      (total, product) => total + product.estimatedValue,
    );
    final exits = movements.where((item) => item.type == 'saida').length;
    return _MetricGrid(
      cards: [
        MetricCard(
          title: 'Valor sem registro no recorte',
          value: currencyFormatter.format(idleValue),
          icon: Icons.savings_outlined,
          description:
              'Estoque atual de produtos ausentes nas últimas 20 movimentações',
          color: const Color(0xff6d5b9b),
        ),
        MetricCard(
          title: 'Produtos sem registro no recorte',
          value: withoutRecentMovement.length.toString(),
          icon: Icons.hourglass_empty_rounded,
          description: 'Ausentes nas últimas 20 movimentações carregadas',
          color: const Color(0xff6d5b9b),
        ),
        MetricCard(
          title: 'Registros de saída no recorte',
          value: exits.toString(),
          icon: Icons.north_east_rounded,
          description: 'Número de registros, não quantidade de itens',
          color: const Color(0xff296a8a),
        ),
        MetricCard(
          title: 'Registros no recorte',
          value: movements.length.toString(),
          icon: Icons.history_rounded,
          description: 'Limite de 20 movimentações recentes',
          trend: 'Recorte parcial',
          color: const Color(0xff157347),
        ),
      ],
    );
  }
}

class _RecentMovements extends StatelessWidget {
  const _RecentMovements({required this.items});
  final List<StockMovement> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return Card(
        margin: EdgeInsets.zero,
        child: EmptyState(
          icon: Icons.swap_vert_rounded,
          title: 'Nenhuma movimentação ainda',
          message:
              'Não há movimentações no recorte recente. Registre uma entrada ou saída para iniciar o histórico.',
          actionLabel: 'Registrar movimentação',
          onAction: () => context.go('/stock'),
        ),
      );
    }
    return Card(
      margin: EdgeInsets.zero,
      child: Column(
        children: [
          for (var index = 0; index < items.take(8).length; index++) ...[
            if (index > 0) const Divider(height: 1),
            _MovementRow(item: items[index]),
          ],
        ],
      ),
    );
  }
}

class _MovementRow extends StatelessWidget {
  const _MovementRow({required this.item});
  final StockMovement item;

  @override
  Widget build(BuildContext context) {
    final (label, icon, color, signal) = switch (item.type) {
      'entrada' => (
          'Entrada',
          Icons.south_west_rounded,
          const Color(0xff157347),
          '+'
        ),
      'saida' => (
          'Saída',
          Icons.north_east_rounded,
          const Color(0xffc13c35),
          '−'
        ),
      _ => ('Ajuste', Icons.tune_rounded, const Color(0xff296a8a), ''),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      child: Row(
        children: [
          CircleAvatar(
            radius: 19,
            backgroundColor: color.withValues(alpha: .09),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.productName ?? 'Produto',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  '${dateTimeFormatter.format(item.created)} • $label',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          Text(
            '$signal${item.quantity}',
            style: TextStyle(color: color, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}
