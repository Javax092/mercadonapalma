import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mercado_na_palma/features/dashboard/presentation/dashboard_page.dart';
import 'package:mercado_na_palma/features/reports/presentation/reports_page.dart';
import 'package:mercado_na_palma/shared/models/dashboard_summary.dart';
import 'package:mercado_na_palma/shared/models/product.dart';
import 'package:mercado_na_palma/shared/models/stock_movement.dart';
import 'package:mercado_na_palma/shared/providers/product_providers.dart';
import 'package:mercado_na_palma/shared/providers/dashboard_providers.dart';
import 'package:mercado_na_palma/shared/providers/stock_providers.dart';

import '../../test_helpers.dart';

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  List<Override> reportOverrides({
    List<Product> products = const [rice, beans],
    List<StockMovement>? movements,
  }) =>
      [
        activeProductsProvider.overrideWith((ref) async => products),
        lowStockProductsProvider.overrideWith((ref) async => [beans]),
        recentMovementsProvider.overrideWith(
          (ref) async => movements ?? [movement],
        ),
      ];

  testWidgets('exibe métricas e abas básicas atuais', (tester) async {
    await setTestSize(tester, 1200);
    await tester.pumpWidget(
      testApp(const ReportsPage(), overrides: reportOverrides()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Relatórios'), findsOneWidget);
    expect(find.text('Estoque baixo'), findsOneWidget);
    expect(find.text('Estoque atual'), findsOneWidget);
    expect(find.text('Movimentações'), findsOneWidget);
    expect(find.text('Produtos abaixo do mínimo'), findsOneWidget);
    expect(find.text('Registros recentes carregados'), findsOneWidget);
    expect(find.text('Produtos distintos no recorte'), findsOneWidget);
    expect(
      find.textContaining('Não representa o histórico completo'),
      findsOneWidget,
    );
  });

  testWidgets('relatório preserva o estado vazio', (tester) async {
    await setTestSize(tester, 1200);
    await tester.pumpWidget(
      testApp(
        const ReportsPage(),
        overrides: [
          activeProductsProvider.overrideWith((ref) async => <Product>[]),
          lowStockProductsProvider.overrideWith((ref) async => <Product>[]),
          recentMovementsProvider.overrideWith(
            (ref) async => <StockMovement>[],
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Nenhum produto com estoque baixo'), findsOneWidget);
    expect(find.textContaining('Sem movimentações no recorte'), findsOneWidget);
  });

  testWidgets('não soma saldos com unidades incompatíveis', (tester) async {
    const milk = Product(
      id: 'milk',
      companyId: 'company-1',
      name: 'Leite',
      costPrice: 4.25,
      salePrice: 6.5,
      currentStock: 3.5,
      minStock: 1,
      unit: 'l',
      active: true,
    );
    const flour = Product(
      id: 'flour',
      companyId: 'company-1',
      name: 'Farinha',
      costPrice: 5.1,
      salePrice: 7.75,
      currentStock: 2.25,
      minStock: 1,
      unit: 'kg',
      active: true,
    );
    await setTestSize(tester, 1200);
    await tester.pumpWidget(
      testApp(
        const ReportsPage(),
        overrides: reportOverrides(products: const [rice, milk, flour]),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Estoque atual'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('kg, un, l e outras unidades não são somadas'),
      findsOneWidget,
    );
    expect(find.textContaining('O estoque soma'), findsNothing);
  });

  testWidgets('dashboard e relatório declaram o mesmo limite recente',
      (tester) async {
    await setTestSize(tester, 1200);
    await tester.pumpWidget(
      testApp(
        const DashboardPage(),
        overrides: [
          dashboardSummaryProvider.overrideWith(
            (ref) async => const DashboardSummary(
              totalProducts: 2,
              lowStockProducts: 1,
              outOfStockProducts: 1,
              movementsToday: 1,
              estimatedStockValue: 200,
            ),
          ),
          activeProductsProvider.overrideWith((ref) async => [rice, beans]),
          lowStockProductsProvider.overrideWith((ref) async => [beans]),
          recentMovementsProvider.overrideWith((ref) async => [movement]),
        ],
      ),
    );
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -1800));
    await tester.pumpAndSettle();
    expect(find.textContaining('Até 20 registros recentes'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    await tester.pumpWidget(
      testApp(const ReportsPage(), overrides: reportOverrides()),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('limite de 20'), findsWidgets);
  });
}
