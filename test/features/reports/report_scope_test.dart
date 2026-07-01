import 'package:flutter_test/flutter_test.dart';
import 'package:mercado_na_palma/features/reports/domain/report_scope.dart';
import 'package:mercado_na_palma/shared/models/stock_movement.dart';

void main() {
  test('recorte vazio informa ausência de movimentações', () {
    final scope = ReportScope(const []);
    expect(scope.recordCount, 0);
    expect(scope.distinctProductCount, 0);
    expect(scope.periodLabel, 'Sem movimentações no recorte recente');
  });

  test('menos de 20 movimentos distingue registros e produtos', () {
    final scope = ReportScope([
      _movement(0, productId: 'a'),
      _movement(1, productId: 'a'),
      _movement(2, productId: 'b'),
    ]);
    expect(scope.recordCount, 3);
    expect(scope.distinctProductCount, 2);
    expect(scope.disclosure, contains('limite de 20'));
  });

  test('mais de 20 movimentos permanece limitado ao recorte recente', () {
    final scope = ReportScope(
      List.generate(25, (index) => _movement(index)),
    );
    expect(scope.recordCount, recentReportLimit);
    expect(scope.movements.map((item) => item.id).toSet(), hasLength(20));
  });

  test('período respeita virada de dia em America Manaus', () {
    final scope = ReportScope([
      _movementAt(DateTime.utc(2026, 7, 1, 3, 30)),
      _movementAt(DateTime.utc(2026, 7, 1, 4, 30), id: 'later'),
    ]);
    expect(scope.periodLabel, contains('30/06/2026 23:30'));
    expect(scope.periodLabel, contains('01/07/2026 00:30'));
    expect(scope.periodLabel, contains('America/Manaus'));
  });
}

StockMovement _movement(int index, {String? productId}) => _movementAt(
      DateTime.utc(2026, 6, 30, 12, index),
      id: 'movement-$index',
      productId: productId ?? 'product-$index',
    );

StockMovement _movementAt(
  DateTime created, {
  String id = 'movement',
  String productId = 'product',
}) =>
    StockMovement(
      id: id,
      companyId: 'company-1',
      productId: productId,
      type: 'entrada',
      quantity: 1.5,
      createdById: 'owner-1',
      created: created,
    );
