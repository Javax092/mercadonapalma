import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mercado_na_palma/features/products/presentation/products_page.dart';
import 'package:mercado_na_palma/shared/models/product.dart';
import 'package:mercado_na_palma/shared/providers/auth_providers.dart';
import 'package:mercado_na_palma/shared/providers/product_providers.dart';

import '../../test_helpers.dart';

void main() {
  testWidgets('lista produtos e seus estados atuais', (tester) async {
    await setTestSize(tester, 768);
    await tester.pumpWidget(
      testApp(
        const ProductsPage(),
        overrides: [
          authControllerProvider.overrideWith(
            (ref) => TestAuthController(owner),
          ),
          productsProvider.overrideWith((ref) async => [rice, beans]),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Arroz 5kg'), findsOneWidget);
    expect(find.text('Feijão 1kg'), findsOneWidget);
    expect(find.text('Sem estoque'), findsWidgets);
  });

  testWidgets('lista vazia apresenta orientação ao usuário', (tester) async {
    await setTestSize(tester, 768);
    await tester.pumpWidget(
      testApp(
        const ProductsPage(),
        overrides: [
          authControllerProvider.overrideWith(
            (ref) => TestAuthController(owner),
          ),
          productsProvider.overrideWith((ref) async => const <Product>[]),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Nenhum produto'), findsOneWidget);
  });

  testWidgets('employee visualiza catálogo sem habilitar cadastro',
      (tester) async {
    await setTestSize(tester, 768);
    await tester.pumpWidget(
      testApp(
        const ProductsPage(),
        overrides: [
          authControllerProvider.overrideWith(
            (ref) => TestAuthController(employee),
          ),
          productsProvider.overrideWith((ref) async => [rice]),
        ],
      ),
    );
    await tester.pumpAndSettle();

    final button = tester.widget<FilledButton>(find.byType(FilledButton).first);
    expect(button.onPressed, isNull);
    expect(find.text('Arroz 5kg'), findsOneWidget);
  });

  testWidgets('digitação rápida publica apenas o último termo após debounce',
      (tester) async {
    await setTestSize(tester, 768);
    await tester.pumpWidget(
      testApp(
        const ProductsPage(),
        overrides: [
          authControllerProvider.overrideWith(
            (ref) => TestAuthController(owner),
          ),
          productsProvider.overrideWith((ref) async => [rice]),
        ],
      ),
    );
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(ProductsPage)),
    );
    final search = find.widgetWithText(
      TextField,
      'Buscar por nome ou código de barras',
    );

    await tester.enterText(search, 'a');
    await tester.pump(const Duration(milliseconds: 150));
    await tester.enterText(search, 'arroz');
    await tester.pump(const Duration(milliseconds: 399));
    expect(container.read(productSearchProvider), '');
    await tester.pump(const Duration(milliseconds: 1));
    expect(container.read(productSearchProvider), 'arroz');
  });

  testWidgets('limpar busca e trocar filtro atualiza o estado uma vez',
      (tester) async {
    await setTestSize(tester, 768);
    await tester.pumpWidget(
      testApp(
        const ProductsPage(),
        overrides: [
          authControllerProvider.overrideWith(
            (ref) => TestAuthController(owner),
          ),
          productsProvider.overrideWith((ref) async => [rice]),
        ],
      ),
    );
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(ProductsPage)),
    );
    final search = find.widgetWithText(
      TextField,
      'Buscar por nome ou código de barras',
    );
    await tester.enterText(search, 'arroz');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.enterText(search, '');
    await tester.pump(const Duration(milliseconds: 400));
    expect(container.read(productSearchProvider), '');

    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(-500, 0),
    );
    await tester.pump();
    await tester.tap(find.text('Ativos'));
    await tester.pump();
    expect(
      container.read(productStockFilterProvider),
      ProductStockFilter.active,
    );
  });

  testWidgets('lista grande usa construção sob demanda sem duplicar itens',
      (tester) async {
    final items = List.generate(
      1000,
      (index) => Product(
        id: 'product-$index',
        companyId: company.id,
        name: 'Produto $index',
        costPrice: 1,
        salePrice: 2,
        currentStock: 10,
        minStock: 2,
        unit: 'un',
        active: true,
      ),
    );
    await setTestSize(tester, 390);
    await tester.pumpWidget(
      testApp(
        const ProductsPage(),
        overrides: [
          authControllerProvider.overrideWith(
            (ref) => TestAuthController(owner),
          ),
          productsProvider.overrideWith((ref) async => items),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Produto 0'), findsOneWidget);
    expect(find.text('Produto 999'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
