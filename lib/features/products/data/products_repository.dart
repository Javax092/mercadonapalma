import 'package:pocketbase/pocketbase.dart';

import '../../../core/errors/api_error_mapper.dart';
import '../../../core/errors/app_exception.dart';
import '../../../shared/models/product.dart';

class ProductsRepository {
  ProductsRepository(this._pb);

  final PocketBase _pb;

  Future<List<Product>> list({
    required String companyId,
    String query = '',
    bool lowStockOnly = false,
    bool activeOnly = true,
  }) async {
    final sanitizedQuery = _filterValue(query.trim());
    final filters = <String>[
      'company = "${_filterValue(companyId)}"',
      if (activeOnly) 'active = true',
      if (sanitizedQuery.isNotEmpty)
        '(name ~ "$sanitizedQuery" || barcode ~ "$sanitizedQuery")',
      if (lowStockOnly) 'current_stock <= min_stock',
    ];

    final result = await _pb.collection('products').getFullList(
          sort: 'name',
          filter: filters.join(' && '),
        );
    return result.map(Product.fromRecord).toList();
  }

  Future<Product> getById(String id) async {
    final record = await _pb.collection('products').getOne(id);
    return Product.fromRecord(record);
  }

  Future<Product> create(Product product) async {
    try {
      final record = await _pb.collection('products').create(
        body: {..._body(product), 'current_stock': 0},
      );
      return Product.fromRecord(record);
    } on ClientException catch (error) {
      throw AppException(
        friendlyApiError(error, fallback: 'Não foi possível criar o produto.'),
      );
    }
  }

  Future<Product> update(Product product) async {
    try {
      final record = await _pb.collection('products').update(
            product.id,
            body: _body(product),
          );
      return Product.fromRecord(record);
    } on ClientException catch (error) {
      throw AppException(
        friendlyApiError(
          error,
          fallback: 'Não foi possível atualizar o produto.',
        ),
      );
    }
  }

  Future<void> deactivate(String id) async {
    try {
      await _pb.collection('products').update(id, body: {'active': false});
    } on ClientException catch (error) {
      throw AppException(
        friendlyApiError(
          error,
          fallback: 'Não foi possível inativar o produto.',
        ),
      );
    }
  }

  Map<String, dynamic> _body(Product product) => {
        'company': product.companyId,
        'name': product.name,
        'barcode': product.barcode,
        'category': product.category,
        'cost_price': product.costPrice,
        'sale_price': product.salePrice,
        'min_stock': product.minStock,
        'unit': product.unit,
        'active': product.active,
      };

  String _filterValue(String value) {
    return value.replaceAll('\\', '\\\\').replaceAll('"', r'\"');
  }
}
