import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/pocketbase_provider.dart';
import '../../features/stock_movements/data/stock_movements_repository.dart';
import '../../features/stock_movements/domain/stock_service.dart';
import '../../features/reports/domain/report_scope.dart';
import '../models/stock_movement.dart';
import 'auth_providers.dart';
import 'product_providers.dart';

final stockMovementsRepositoryProvider =
    Provider<StockMovementsRepository>((ref) {
  return StockMovementsRepository(ref.watch(pocketBaseProvider));
});

final stockServiceProvider = Provider<StockService>((ref) {
  return StockService(
    ref.watch(productsRepositoryProvider),
    ref.watch(stockMovementsRepositoryProvider),
  );
});

final recentMovementsProvider =
    FutureProvider<List<StockMovement>>((ref) async {
  final companyId = ref.watch(
    authControllerProvider.select((state) => state.user?.companyId),
  );
  if (companyId == null) return [];
  return ref
      .watch(stockMovementsRepositoryProvider)
      .recent(companyId: companyId, limit: recentReportLimit);
});
