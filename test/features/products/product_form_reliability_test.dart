import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mercado_na_palma/core/errors/app_exception.dart';
import 'package:mercado_na_palma/features/products/data/products_repository.dart';
import 'package:mercado_na_palma/features/products/presentation/product_form_page.dart';
import 'package:mercado_na_palma/shared/models/product.dart';
import 'package:mercado_na_palma/shared/providers/auth_providers.dart';
import 'package:mercado_na_palma/shared/providers/product_providers.dart';
import 'package:pocketbase/pocketbase.dart';

import '../../test_helpers.dart';

void main() {
  testWidgets('falha ao salvar preserva os dados preenchidos', (tester) async {
    final repository = _FailingProductsRepository();
    await setTestSize(tester, 800, height: 1200);
    await tester.pumpWidget(
      testApp(
        const ProductFormPage(),
        overrides: [
          authControllerProvider.overrideWith(
            (ref) => TestAuthController(owner),
          ),
          productsRepositoryProvider.overrideWithValue(repository),
        ],
      ),
    );

    await tester.enterText(find.widgetWithText(TextField, 'Nome'), 'Café 500g');
    await tester.tap(find.byIcon(Icons.save_outlined));
    await tester.pumpAndSettle();

    expect(repository.calls, 1);
    expect(find.text('Café 500g'), findsOneWidget);
    expect(find.text('Falha controlada no teste.'), findsOneWidget);
  });

  testWidgets('toque duplo dispara apenas um salvamento', (tester) async {
    final repository = _PendingProductsRepository();
    await setTestSize(tester, 800, height: 1200);
    await tester.pumpWidget(
      testApp(
        const ProductFormPage(),
        overrides: [
          authControllerProvider.overrideWith(
            (ref) => TestAuthController(owner),
          ),
          productsRepositoryProvider.overrideWithValue(repository),
        ],
      ),
    );

    await tester.enterText(find.widgetWithText(TextField, 'Nome'), 'Café 500g');
    final save = find.byIcon(Icons.save_outlined);
    await tester.tap(save);
    await tester.tap(save, warnIfMissed: false);
    expect(repository.calls, 1);

    repository.completer.completeError(AppException('Falha esperada.'));
    await tester.pumpAndSettle();
    expect(find.text('Café 500g'), findsOneWidget);
  });

  testWidgets('cancelar confirmação não desativa produto', (tester) async {
    final repository = _EditableProductsRepository();
    await setTestSize(tester, 800, height: 1200);
    await tester.pumpWidget(
      testApp(
        const ProductFormPage(productId: 'product-1'),
        overrides: [
          authControllerProvider.overrideWith(
            (ref) => TestAuthController(owner),
          ),
          productsRepositoryProvider.overrideWithValue(repository),
        ],
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    expect(find.text('Desativar produto?'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(repository.deactivateCalls, 0);
  });

  testWidgets('confirmar desativação executa uma única chamada',
      (tester) async {
    final repository = _EditableProductsRepository();
    await setTestSize(tester, 800, height: 1200);
    await tester.pumpWidget(
      testApp(
        const ProductFormPage(productId: 'product-1'),
        overrides: [
          authControllerProvider.overrideWith(
            (ref) => TestAuthController(owner),
          ),
          productsRepositoryProvider.overrideWithValue(repository),
        ],
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Desativar'));
    await tester.pumpAndSettle();
    expect(repository.deactivateCalls, 1);
  });
}

class _FailingProductsRepository extends ProductsRepository {
  _FailingProductsRepository() : super(PocketBase('http://test.invalid'));

  int calls = 0;

  @override
  Future<Product> create(Product product) async {
    calls++;
    throw AppException('Falha controlada no teste.');
  }
}

class _PendingProductsRepository extends ProductsRepository {
  _PendingProductsRepository() : super(PocketBase('http://test.invalid'));

  int calls = 0;
  final completer = Completer<Product>();

  @override
  Future<Product> create(Product product) {
    calls++;
    return completer.future;
  }
}

class _EditableProductsRepository extends ProductsRepository {
  _EditableProductsRepository() : super(PocketBase('http://test.invalid'));

  int deactivateCalls = 0;

  @override
  Future<Product> getById(String id) async => rice;

  @override
  Future<void> deactivate(String id) async {
    deactivateCalls++;
    throw AppException('Falha esperada para manter a tela aberta.');
  }
}
