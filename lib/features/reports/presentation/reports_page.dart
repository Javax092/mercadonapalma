import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/formatters.dart';
import '../domain/report_scope.dart';
import '../../../shared/models/product.dart';
import '../../../shared/models/stock_movement.dart';
import '../../../shared/providers/product_providers.dart';
import '../../../shared/providers/stock_providers.dart';
import '../../../shared/widgets/async_value_view.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/ui_components.dart';

class ReportsPage extends ConsumerWidget {
  const ReportsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lowStock = ref.watch(lowStockProductsProvider);
    final products = ref.watch(activeProductsProvider);
    final movements = ref.watch(recentMovementsProvider);
    final productItems = products.valueOrNull ?? const <Product>[];
    final lowItems = lowStock.valueOrNull ?? const <Product>[];
    final movementItems = movements.valueOrNull ?? const <StockMovement>[];
    final movementScope = ReportScope(movementItems);
    final stockValue = productItems.fold<double>(
      0,
      (total, item) => total + item.estimatedValue,
    );
    final mobile = MediaQuery.sizeOf(context).width < 600;
    final horizontalPadding = mobile ? 16.0 : 24.0;

    return DefaultTabController(
      length: 3,
      child: PageContent(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                mobile ? 20 : 26,
                horizontalPadding,
                18,
              ),
              child: Column(
                children: [
                  const ResponsivePageHeader(
                    eyebrow: 'Análise gerencial',
                    title: 'Relatórios',
                    subtitle:
                        'Leitura executiva do estoque para orientar compras e reduzir rupturas.',
                  ),
                  const SizedBox(height: 22),
                  _ReportMetrics(
                    purchaseItems: lowItems.length,
                    stockValue: stockValue,
                    movementRecords: movementScope.recordCount,
                    distinctProducts: movementScope.distinctProductCount,
                  ),
                  const SizedBox(height: 12),
                  _ReportScopeNotice(scope: movementScope),
                ],
              ),
            ),
            Container(
              margin: EdgeInsets.symmetric(horizontal: horizontalPadding),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(
                  top: BorderSide(color: Color(0xffe2e9e5)),
                  left: BorderSide(color: Color(0xffe2e9e5)),
                  right: BorderSide(color: Color(0xffe2e9e5)),
                ),
                borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
              ),
              child: const TabBar(
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                dividerHeight: 0,
                tabs: [
                  Tab(
                    icon: Icon(Icons.warning_amber_rounded, size: 19),
                    text: 'Estoque baixo',
                  ),
                  Tab(
                    icon: Icon(Icons.inventory_2_outlined, size: 19),
                    text: 'Estoque atual',
                  ),
                  Tab(
                    icon: Icon(Icons.swap_vert_rounded, size: 19),
                    text: 'Movimentações',
                  ),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  AsyncValueView(
                    value: lowStock,
                    onRetry: () async {
                      final _ =
                          await ref.refresh(lowStockProductsProvider.future);
                    },
                    data: (items) => _LowStockReport(items: items),
                  ),
                  AsyncValueView(
                    value: products,
                    onRetry: () async {
                      final _ =
                          await ref.refresh(activeProductsProvider.future);
                    },
                    data: (items) => _CurrentStockReport(items: items),
                  ),
                  AsyncValueView(
                    value: movements,
                    onRetry: () async {
                      final _ =
                          await ref.refresh(recentMovementsProvider.future);
                    },
                    data: (items) => _MovementsReport(
                      scope: ReportScope(items),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReportScopeNotice extends StatelessWidget {
  const _ReportScopeNotice({required this.scope});

  final ReportScope scope;

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Período e escopo do relatório',
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Theme.of(context).dividerColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Período carregado: ${scope.periodLabel}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 3),
              Text(
                scope.disclosure,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      );
}

class _ReportMetrics extends StatelessWidget {
  const _ReportMetrics({
    required this.purchaseItems,
    required this.stockValue,
    required this.movementRecords,
    required this.distinctProducts,
  });
  final int purchaseItems;
  final double stockValue;
  final int movementRecords;
  final int distinctProducts;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final children = [
            MetricCard(
              title: 'Produtos abaixo do mínimo',
              value: purchaseItems.toString(),
              icon: Icons.shopping_cart_checkout_rounded,
              description: 'Produtos no mínimo ou abaixo',
              color: const Color(0xffa45a00),
            ),
            MetricCard(
              title: 'Valor estimado do estoque atual',
              value: currencyFormatter.format(stockValue),
              icon: Icons.account_balance_wallet_outlined,
              description: 'Estimativa pelo preço de custo',
            ),
            MetricCard(
              title: 'Registros recentes carregados',
              value: movementRecords.toString(),
              icon: Icons.analytics_outlined,
              description:
                  'Até $recentReportLimit movimentações; não é o histórico completo',
              color: const Color(0xff296a8a),
            ),
            MetricCard(
              title: 'Produtos distintos no recorte',
              value: distinctProducts.toString(),
              icon: Icons.category_outlined,
              description: 'Produtos presentes nas movimentações carregadas',
              color: const Color(0xff6d5b9b),
            ),
          ];
          if (constraints.maxWidth < 760) {
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (var i = 0; i < children.length; i++) ...[
                    SizedBox(width: 248, height: 250, child: children[i]),
                    if (i < children.length - 1) const SizedBox(width: 10),
                  ],
                ],
              ),
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < children.length; i++) ...[
                Expanded(child: SizedBox(height: 250, child: children[i])),
                if (i < children.length - 1) const SizedBox(width: 12),
              ],
            ],
          );
        },
      );
}

class _LowStockReport extends StatelessWidget {
  const _LowStockReport({required this.items});
  final List<Product> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return EmptyState(
        icon: Icons.check_circle_outline,
        title: 'Nenhum produto com estoque baixo',
        message: 'Seu estoque está em dia. Continue acompanhando por aqui.',
        actionLabel: 'Ver produtos',
        onAction: () => context.go('/products'),
      );
    }
    final sorted = [...items]..sort((a, b) {
        if (a.isOutOfStock != b.isOutOfStock) return a.isOutOfStock ? -1 : 1;
        return a.currentStock.compareTo(b.currentStock);
      });
    return _ReportBody(
      insight: AlertCard(
        title:
            '${items.length} ${items.length == 1 ? 'item precisa' : 'itens precisam'} de compra',
        message:
            'Os produtos zerados aparecem primeiro porque representam risco imediato de perda de venda.',
        icon: Icons.priority_high_rounded,
        tone: items.any((item) => item.isOutOfStock)
            ? AlertTone.danger
            : AlertTone.warning,
      ),
      content: MediaQuery.sizeOf(context).width < 760
          ? Card(
              margin: EdgeInsets.zero,
              child: Column(
                children: [
                  for (var index = 0; index < sorted.length; index++) ...[
                    if (index > 0) const Divider(height: 1),
                    _LowStockMobileRow(product: sorted[index]),
                  ],
                ],
              ),
            )
          : AppDataTable(
              header: const _SimpleHeader(
                labels: ['PRIORIDADE', 'PRODUTO', 'ATUAL', 'MÍNIMO', 'AÇÃO'],
              ),
              rows: [for (final item in sorted) _LowStockRow(product: item)],
            ),
    );
  }
}

class _CurrentStockReport extends StatelessWidget {
  const _CurrentStockReport({required this.items});
  final List<Product> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return EmptyState(
        icon: Icons.inventory_2_outlined,
        title: 'Nenhum relatório de estoque ainda',
        message: 'Cadastre produtos para visualizar o estoque atual.',
        actionLabel: 'Cadastrar produto',
        onAction: () => context.go('/products/new'),
      );
    }
    return _ReportBody(
      insight: AlertCard(
        title: '${items.length} produtos ativos sob controle',
        message:
            'Cada saldo é exibido em sua própria unidade. kg, un, l e outras unidades não são somadas.',
        icon: Icons.inventory_2_outlined,
        tone: AlertTone.info,
      ),
      content: Card(
        margin: EdgeInsets.zero,
        child: Column(
          children: [
            for (var index = 0; index < items.length; index++) ...[
              if (index > 0) const Divider(height: 1),
              ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 5),
                title: Text(
                  items[index].name,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  items[index].category?.isNotEmpty == true
                      ? items[index].category!
                      : 'Sem categoria',
                ),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${items[index].currentStock} ${items[index].unit}',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    Text(
                      currencyFormatter.format(items[index].estimatedValue),
                      style: Theme.of(context).textTheme.bodySmall,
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

class _MovementsReport extends StatelessWidget {
  const _MovementsReport({required this.scope});
  final ReportScope scope;

  @override
  Widget build(BuildContext context) {
    final items = scope.movements;
    if (scope.isEmpty) {
      return EmptyState(
        icon: Icons.swap_vert_rounded,
        title: 'Nenhuma movimentação ainda',
        message:
            'Não há registros no recorte recente. Registre uma movimentação para iniciar o histórico.',
        actionLabel: 'Registrar movimentação',
        onAction: () => context.go('/stock'),
      );
    }
    final counts = <String, int>{};
    final names = <String, String>{};
    for (final item in items) {
      counts[item.productId] = (counts[item.productId] ?? 0) + 1;
      names[item.productId] = item.productName ?? 'Produto';
    }
    final leader = counts.entries.reduce((a, b) => a.value >= b.value ? a : b);
    return _ReportBody(
      insight: AlertCard(
        title: 'Mais registros no recorte: ${names[leader.key]}',
        message:
            '${leader.value} registros entre os ${scope.recordCount} carregados. Isso não representa quantidade movimentada.',
        icon: Icons.insights_rounded,
        tone: AlertTone.info,
      ),
      content: Card(
        margin: EdgeInsets.zero,
        child: Column(
          children: [
            for (var index = 0; index < items.length; index++) ...[
              if (index > 0) const Divider(height: 1),
              _MovementReportRow(item: items[index]),
            ],
          ],
        ),
      ),
    );
  }
}

class _ReportBody extends StatelessWidget {
  const _ReportBody({required this.insight, required this.content});
  final Widget insight;
  final Widget content;

  @override
  Widget build(BuildContext context) {
    final horizontalPadding =
        MediaQuery.sizeOf(context).width < 600 ? 16.0 : 24.0;
    return ListView(
      padding: EdgeInsets.fromLTRB(
        horizontalPadding,
        16,
        horizontalPadding,
        40,
      ),
      children: [insight, const SizedBox(height: 14), content],
    );
  }
}

class _SimpleHeader extends StatelessWidget {
  const _SimpleHeader({required this.labels});
  final List<String> labels;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
        child: Row(
          children: [
            for (final label in labels)
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
          ],
        ),
      );
}

class _LowStockRow extends StatelessWidget {
  const _LowStockRow({required this.product});
  final Product product;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: StatusBadge(
                status:
                    product.isOutOfStock ? StockStatus.empty : StockStatus.low,
              ),
            ),
            Expanded(
              child: Text(
                product.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            Expanded(child: Text('${product.currentStock} ${product.unit}')),
            Expanded(child: Text('${product.minStock} ${product.unit}')),
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () =>
                      context.go('/stock?product=${product.id}&type=entrada'),
                  child: const Text('Registrar entrada'),
                ),
              ),
            ),
          ],
        ),
      );
}

class _LowStockMobileRow extends StatelessWidget {
  const _LowStockMobileRow({required this.product});
  final Product product;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                StatusBadge(
                  status: product.isOutOfStock
                      ? StockStatus.empty
                      : StockStatus.low,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Atual: ${product.currentStock} ${product.unit}  •  Mínimo: ${product.minStock} ${product.unit}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            ActionButton(
              label: 'Registrar entrada',
              icon: Icons.add_circle_outline,
              style: ActionButtonStyle.subtle,
              compact: true,
              onPressed: () =>
                  context.go('/stock?product=${product.id}&type=entrada'),
            ),
          ],
        ),
      );
}

class _MovementReportRow extends StatelessWidget {
  const _MovementReportRow({required this.item});
  final StockMovement item;

  @override
  Widget build(BuildContext context) {
    final (label, color, signal) = switch (item.type) {
      'entrada' => ('Entrada', const Color(0xff157347), '+'),
      'saida' => ('Saída', const Color(0xffc13c35), '−'),
      _ => ('Ajuste', const Color(0xff296a8a), ''),
    };
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 5),
      leading: CircleAvatar(
        backgroundColor: color.withValues(alpha: .09),
        child: Icon(
          item.type == 'entrada'
              ? Icons.south_west_rounded
              : item.type == 'saida'
                  ? Icons.north_east_rounded
                  : Icons.tune_rounded,
          color: color,
          size: 18,
        ),
      ),
      title: Text(
        item.productName ?? 'Produto',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      subtitle: Text(dateTimeFormatter.format(item.created)),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(label, style: TextStyle(color: color, fontSize: 12)),
          Text(
            '$signal${item.quantity}',
            style: TextStyle(color: color, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}
