import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/dashboard_summary.dart';
import 'auth_providers.dart';
import 'product_providers.dart';
import 'stock_providers.dart';

final dashboardSummaryProvider = FutureProvider<DashboardSummary>((ref) async {
  final companyId = ref.watch(
    authControllerProvider.select((state) => state.user?.companyId),
  );
  final products = await ref.watch(activeProductsProvider.future);
  final movementsToday = companyId == null
      ? 0
      : await ref
          .watch(stockMovementsRepositoryProvider)
          .countToday(companyId: companyId);

  return DashboardSummary(
    totalProducts: products.length,
    lowStockProducts: products.where((product) => product.isLowStock).length,
    outOfStockProducts:
        products.where((product) => product.isOutOfStock).length,
    movementsToday: movementsToday,
    estimatedStockValue: products.fold<double>(
      0,
      (total, product) => total + product.estimatedValue,
    ),
  );
});
