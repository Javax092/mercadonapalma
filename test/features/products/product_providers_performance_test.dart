import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mercado_na_palma/features/products/data/products_repository.dart';
import 'package:mercado_na_palma/shared/models/product.dart';
import 'package:mercado_na_palma/shared/providers/auth_providers.dart';
import 'package:mercado_na_palma/shared/providers/product_providers.dart';
import 'package:pocketbase/pocketbase.dart';

import '../../test_helpers.dart';

void main() {
  test('troca de usuário recarrega produtos para a nova empresa', () async {
    final auth = TestAuthController(owner);
    final repository = _CompanyRecordingRepository();
    final container = ProviderContainer(
      overrides: [
        authControllerProvider.overrideWith((ref) => auth),
        productsRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);

    final first = await container.read(activeProductsProvider.future);
    expect(first.single.companyId, 'company-1');

    auth.setUser(secondOwner);
    final second = await container.read(activeProductsProvider.future);
    expect(second.single.companyId, 'company-2');
    expect(repository.companyIds, ['company-1', 'company-2']);
  });

  test('estoque baixo reutiliza a lista ativa sem segunda consulta', () async {
    final repository = _CompanyRecordingRepository();
    final container = ProviderContainer(
      overrides: [
        authControllerProvider.overrideWith(
          (ref) => TestAuthController(owner),
        ),
        productsRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);

    final lowStock = await container.read(lowStockProductsProvider.future);
    expect(lowStock, isEmpty);
    expect(repository.companyIds, ['company-1']);
  });
}

class _CompanyRecordingRepository extends ProductsRepository {
  _CompanyRecordingRepository() : super(PocketBase('http://test.invalid'));

  final companyIds = <String>[];

  @override
  Future<List<Product>> list({
    required String companyId,
    String query = '',
    bool lowStockOnly = false,
    bool activeOnly = true,
  }) async {
    companyIds.add(companyId);
    return [
      Product(
        id: 'product-$companyId',
        companyId: companyId,
        name: 'Produto $companyId',
        costPrice: 1,
        salePrice: 2,
        currentStock: 10,
        minStock: 2,
        unit: 'un',
        active: true,
      ),
    ];
  }
}
