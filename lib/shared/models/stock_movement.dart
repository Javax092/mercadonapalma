import 'package:pocketbase/pocketbase.dart';

class StockMovement {
  const StockMovement({
    required this.id,
    required this.companyId,
    required this.productId,
    required this.type,
    required this.quantity,
    required this.createdById,
    required this.created,
    this.reason,
    this.unitCost,
    this.totalValue,
    this.productName,
    this.previousStock,
    this.resultingStock,
  });

  final String id;
  final String companyId;
  final String productId;
  final String type;
  final double quantity;
  final String? reason;
  final double? unitCost;
  final double? totalValue;
  final String createdById;
  final DateTime created;
  final String? productName;
  final double? previousStock;
  final double? resultingStock;

  factory StockMovement.fromRecord(RecordModel record) {
    final data = record.data;
    final expandedProducts = record.expand['product'];
    final product = expandedProducts == null || expandedProducts.isEmpty
        ? null
        : expandedProducts.first;

    return StockMovement(
      id: record.id,
      companyId: data['company']?.toString() ?? '',
      productId: data['product']?.toString() ?? '',
      type: data['type']?.toString() ?? 'entrada',
      quantity: _number(data['quantity']),
      reason: data['reason']?.toString(),
      unitCost: _optionalNumber(data['unit_cost']),
      totalValue: _optionalNumber(data['total_value']),
      createdById: data['created_by']?.toString() ?? '',
      created: DateTime.tryParse(record.created) ?? DateTime.now(),
      productName: product?.data['name']?.toString(),
      previousStock: _optionalNumber(data['previous_stock']),
      resultingStock: _optionalNumber(data['resulting_stock']),
    );
  }
}

double _number(Object? value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0;
}

double? _optionalNumber(Object? value) {
  if (value == null || value.toString().isEmpty) return null;
  return _number(value);
}
