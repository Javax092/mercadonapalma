import 'package:pocketbase/pocketbase.dart';

import '../../../core/errors/api_error_mapper.dart';
import '../../../core/errors/app_exception.dart';
import '../../../shared/models/stock_movement.dart';

class StockMovementsRepository {
  StockMovementsRepository(this._pb);

  final PocketBase _pb;

  Future<List<StockMovement>> recent({
    required String companyId,
    int limit = 20,
  }) async {
    final result = await _pb.collection('stock_movements').getList(
          page: 1,
          perPage: limit,
          sort: '-created',
          filter: 'company = "${_filterValue(companyId)}"',
          expand: 'product',
        );
    return result.items.map(StockMovement.fromRecord).toList();
  }

  Future<int> countToday({required String companyId}) async {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day).toUtc();
    final result = await _pb.collection('stock_movements').getList(
          page: 1,
          perPage: 1,
          filter: [
            'company = "${_filterValue(companyId)}"',
            'created >= "${startOfDay.toIso8601String()}"',
          ].join(' && '),
        );
    return result.totalItems;
  }

  Future<void> create({
    required String companyId,
    required String productId,
    required String type,
    required double quantity,
    required String createdById,
    String? reason,
    double? unitCost,
  }) async {
    try {
      await _pb.send(
        '/api/mercado/stock-movements',
        method: 'POST',
        body: {
          'company': companyId,
          'product': productId,
          'type': type,
          'quantity': quantity,
          'reason': reason,
          'unit_cost': unitCost,
          // O backend sempre usa o usuário autenticado; mantido no payload
          // apenas para compatibilidade com o contrato anterior.
          'created_by': createdById,
        },
      );
    } on ClientException catch (error) {
      throw AppException(
        friendlyApiError(
          error,
          fallback: 'Não foi possível registrar a movimentação.',
        ),
      );
    }
  }

  String _filterValue(String value) {
    return value.replaceAll('\\', '\\\\').replaceAll('"', r'\"');
  }
}
