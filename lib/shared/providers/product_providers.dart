import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/pocketbase_provider.dart';
import '../../features/products/data/products_repository.dart';
import '../models/product.dart';
import 'auth_providers.dart';

final productsRepositoryProvider = Provider<ProductsRepository>((ref) {
  return ProductsRepository(ref.watch(pocketBaseProvider));
});

final productSearchProvider = StateProvider<String>((ref) => '');

enum ProductStockFilter { all, lowStock, outOfStock, active }

final productStockFilterProvider =
    StateProvider<ProductStockFilter>((ref) => ProductStockFilter.all);

final activeProductsProvider = FutureProvider<List<Product>>((ref) async {
  final companyId = ref.watch(
    authControllerProvider.select((state) => state.user?.companyId),
  );
  if (companyId == null) return [];
  return ref.watch(productsRepositoryProvider).list(companyId: companyId);
});

final productsProvider = FutureProvider<List<Product>>((ref) async {
  final companyId = ref.watch(
    authControllerProvider.select((state) => state.user?.companyId),
  );
  if (companyId == null) return [];
  final query = ref.watch(productSearchProvider);
  final filter = ref.watch(productStockFilterProvider);

  final products = await ref.watch(productsRepositoryProvider).list(
        companyId: companyId,
        query: query,
        activeOnly: false,
      );
  return switch (filter) {
    ProductStockFilter.all => products,
    ProductStockFilter.lowStock => products
        .where(
          (product) =>
              product.active && product.isLowStock && !product.isOutOfStock,
        )
        .toList(),
    ProductStockFilter.outOfStock => products
        .where((product) => product.active && product.isOutOfStock)
        .toList(),
    ProductStockFilter.active =>
      products.where((product) => product.active).toList(),
  };
});

final lowStockProductsProvider = FutureProvider<List<Product>>((ref) async {
  final products = await ref.watch(activeProductsProvider.future);
  return products.where((product) => product.isLowStock).toList();
});
