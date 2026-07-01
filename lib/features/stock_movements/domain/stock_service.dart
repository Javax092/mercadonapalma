import '../../../core/errors/app_exception.dart';
import '../../products/data/products_repository.dart';
import '../data/stock_movements_repository.dart';

class StockService {
  StockService(this._productsRepository, this._movementsRepository);

  final ProductsRepository _productsRepository;
  final StockMovementsRepository _movementsRepository;

  Future<void> registerMovement({
    required String companyId,
    required String productId,
    required String type,
    required double quantity,
    required String userId,
    String? reason,
    double? unitCost,
  }) async {
    if ((type == 'ajuste' && quantity < 0) ||
        (type != 'ajuste' && quantity <= 0)) {
      throw AppException(
        type == 'ajuste'
            ? 'O novo estoque não pode ser negativo.'
            : 'Informe uma quantidade maior que zero.',
      );
    }

    final product = await _productsRepository.getById(productId);
    if (product.companyId != companyId) {
      throw AppException('Produto não pertence à empresa atual.');
    }

    final nextStock = switch (type) {
      'entrada' => product.currentStock + quantity,
      'saida' => product.currentStock - quantity,
      'ajuste' => quantity,
      _ => throw AppException('Tipo de movimentação inválido.'),
    };

    if (nextStock < 0) {
      throw AppException('Estoque insuficiente para esta saída.');
    }
    if (type == 'ajuste' &&
        nextStock < product.currentStock &&
        (reason == null || reason.trim().isEmpty)) {
      throw AppException('Informe uma justificativa para reduzir o estoque.');
    }

    await _movementsRepository.create(
      companyId: companyId,
      productId: productId,
      type: type,
      quantity: quantity,
      createdById: userId,
      reason: reason,
      unitCost: unitCost,
    );
  }
}
