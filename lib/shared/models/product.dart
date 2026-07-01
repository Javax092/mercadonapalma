import 'package:pocketbase/pocketbase.dart';

class Product {
  const Product({
    required this.id,
    required this.companyId,
    required this.name,
    required this.costPrice,
    required this.salePrice,
    required this.currentStock,
    required this.minStock,
    required this.unit,
    required this.active,
    this.barcode,
    this.category,
  });

  final String id;
  final String companyId;
  final String name;
  final String? barcode;
  final String? category;
  final double costPrice;
  final double salePrice;
  final double currentStock;
  final double minStock;
  final String unit;
  final bool active;

  bool get isLowStock => currentStock <= minStock;
  bool get isOutOfStock => currentStock <= 0;
  String get stockStatus => isOutOfStock
      ? 'Sem estoque'
      : isLowStock
          ? 'Baixo estoque'
          : 'OK';
  double get estimatedValue => currentStock * costPrice;

  factory Product.fromRecord(RecordModel record) {
    final data = record.data;
    return Product(
      id: record.id,
      companyId: data['company']?.toString() ?? '',
      name: data['name']?.toString() ?? '',
      barcode: data['barcode']?.toString(),
      category: data['category']?.toString(),
      costPrice: _number(data['cost_price']),
      salePrice: _number(data['sale_price']),
      currentStock: _number(data['current_stock']),
      minStock: _number(data['min_stock']),
      unit: data['unit']?.toString() ?? 'un',
      active: data['active'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'company': companyId,
        'name': name,
        'barcode': barcode,
        'category': category,
        'cost_price': costPrice,
        'sale_price': salePrice,
        'current_stock': currentStock,
        'min_stock': minStock,
        'unit': unit,
        'active': active,
      };

  Product copyWith({
    String? id,
    String? companyId,
    String? name,
    String? barcode,
    String? category,
    double? costPrice,
    double? salePrice,
    double? currentStock,
    double? minStock,
    String? unit,
    bool? active,
  }) {
    return Product(
      id: id ?? this.id,
      companyId: companyId ?? this.companyId,
      name: name ?? this.name,
      barcode: barcode ?? this.barcode,
      category: category ?? this.category,
      costPrice: costPrice ?? this.costPrice,
      salePrice: salePrice ?? this.salePrice,
      currentStock: currentStock ?? this.currentStock,
      minStock: minStock ?? this.minStock,
      unit: unit ?? this.unit,
      active: active ?? this.active,
    );
  }
}

double _number(Object? value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0;
}
