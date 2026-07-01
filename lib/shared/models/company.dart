import 'package:pocketbase/pocketbase.dart';

class Company {
  const Company({
    required this.id,
    required this.name,
    required this.ownerId,
    required this.active,
    required this.plan,
    this.document,
    this.phone,
    this.city,
    this.allowNegativeStock = false,
    this.defaultMinStock = 0,
    this.demoMode = false,
  });

  final String id;
  final String name;
  final String ownerId;
  final bool active;
  final String plan;
  final String? document;
  final String? phone;
  final String? city;
  final bool allowNegativeStock;
  final double defaultMinStock;
  final bool demoMode;

  factory Company.fromRecord(RecordModel record) {
    final data = record.data;
    return Company(
      id: record.id,
      name: data['name']?.toString() ?? '',
      ownerId: data['owner']?.toString() ?? '',
      active: data['active'] == true,
      plan: data['plan']?.toString() ?? 'free',
      document: data['document']?.toString(),
      phone: data['phone']?.toString(),
      city: data['city']?.toString(),
      allowNegativeStock: data['allow_negative_stock'] == true,
      defaultMinStock: _number(data['default_min_stock']),
      demoMode: data['demo_mode'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'document': document,
        'phone': phone,
        'city': city,
        'owner': ownerId,
        'active': active,
        'plan': plan,
        'allow_negative_stock': allowNegativeStock,
        'default_min_stock': defaultMinStock,
        'demo_mode': demoMode,
      };
}

double _number(Object? value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0;
}
