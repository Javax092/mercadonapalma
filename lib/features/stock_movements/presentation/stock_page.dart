import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/models/product.dart';
import '../../../shared/models/stock_movement.dart';
import '../../../shared/providers/auth_providers.dart';
import '../../../shared/providers/company_providers.dart';
import '../../../shared/providers/dashboard_providers.dart';
import '../../../shared/providers/product_providers.dart';
import '../../../shared/providers/stock_providers.dart';
import '../../../shared/widgets/async_value_view.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/ui_components.dart';

class StockPage extends ConsumerStatefulWidget {
  const StockPage({this.initialProductId, this.initialType, super.key});

  final String? initialProductId;
  final String? initialType;

  @override
  ConsumerState<StockPage> createState() => _StockPageState();
}

class _StockPageState extends ConsumerState<StockPage> {
  final _formKey = GlobalKey<FormState>();
  Product? _selectedProduct;
  late String _type;
  final _quantity = TextEditingController();
  final _unitCost = TextEditingController();
  final _reason = TextEditingController();
  bool _saving = false;

  double get _parsedQuantity =>
      double.tryParse(_quantity.text.replaceAll(',', '.')) ?? 0;

  bool get _exceedsStock =>
      _type == 'saida' &&
      _selectedProduct != null &&
      _parsedQuantity > _selectedProduct!.currentStock &&
      ref.read(currentCompanyProvider).valueOrNull?.allowNegativeStock != true;

  bool get _requiresAdjustmentReason =>
      _type == 'ajuste' &&
      _selectedProduct != null &&
      _parsedQuantity < _selectedProduct!.currentStock &&
      _reason.text.trim().isEmpty;

  @override
  void initState() {
    super.initState();
    _type = const ['entrada', 'saida', 'ajuste'].contains(widget.initialType)
        ? widget.initialType!
        : 'entrada';
  }

  @override
  void dispose() {
    _quantity.dispose();
    _unitCost.dispose();
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(activeProductsProvider);
    final movements = ref.watch(recentMovementsProvider);
    final mobile = MediaQuery.sizeOf(context).width < 600;

    return PageContent(
      maxWidth: 1080,
      child: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.fromLTRB(
          mobile ? 16 : 20,
          mobile ? 20 : 24,
          mobile ? 16 : 20,
          40,
        ),
        children: [
          const ResponsivePageHeader(
            eyebrow: 'Operação de estoque',
            title: 'Movimentações de estoque',
            subtitle:
                'Registre cada alteração com segurança e confira antes de salvar.',
          ),
          const SizedBox(height: 20),
          AsyncValueView(
            value: products,
            onRetry: () async {
              final _ = await ref.refresh(activeProductsProvider.future);
            },
            data: (items) {
              if (items.isEmpty) {
                return Card(
                  margin: EdgeInsets.zero,
                  child: EmptyState(
                    icon: Icons.inventory_2_outlined,
                    title: 'Nenhum produto cadastrado ainda',
                    message:
                        'Cadastre um produto antes de registrar uma movimentação.',
                    actionLabel: 'Cadastrar primeiro produto',
                    onAction: () => context.go('/products/new'),
                  ),
                );
              }
              _syncSelection(items);
              return Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const _StepTitle(number: 1, title: 'Escolha o produto'),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<Product>(
                          initialValue: _selectedProduct,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Produto',
                            prefixIcon: Icon(Icons.inventory_2_outlined),
                          ),
                          items: items
                              .map(
                                (product) => DropdownMenuItem(
                                  value: product,
                                  child: Text(
                                    product.name,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (value) =>
                              setState(() => _selectedProduct = value),
                        ),
                        const SizedBox(height: 12),
                        _CurrentStock(product: _selectedProduct!),
                        const Divider(height: 36),
                        const _StepTitle(number: 2, title: 'Escolha o tipo'),
                        const SizedBox(height: 12),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: SegmentedButton<String>(
                            showSelectedIcon: false,
                            segments: const [
                              ButtonSegment(
                                value: 'entrada',
                                label: Text('Entrada'),
                                icon: Icon(Icons.add_circle_outline),
                              ),
                              ButtonSegment(
                                value: 'saida',
                                label: Text('Saída'),
                                icon: Icon(Icons.remove_circle_outline),
                              ),
                              ButtonSegment(
                                value: 'ajuste',
                                label: Text('Ajuste'),
                                icon: Icon(Icons.tune_rounded),
                              ),
                            ],
                            selected: {_type},
                            onSelectionChanged: (value) => setState(() {
                              _type = value.first;
                              _quantity.clear();
                            }),
                          ),
                        ),
                        const Divider(height: 36),
                        const _StepTitle(
                          number: 3,
                          title: 'Informe a quantidade',
                        ),
                        const SizedBox(height: 12),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final fields = [
                              TextFormField(
                                controller: _quantity,
                                onChanged: (_) => setState(() {}),
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                decoration: InputDecoration(
                                  labelText: _type == 'ajuste'
                                      ? 'Novo estoque'
                                      : 'Quantidade',
                                  suffixText: _selectedProduct!.unit,
                                ),
                                validator: (value) {
                                  final parsed = double.tryParse(
                                    (value ?? '').replaceAll(',', '.'),
                                  );
                                  if (value == null || value.trim().isEmpty) {
                                    return _type == 'ajuste'
                                        ? 'Informe o novo estoque.'
                                        : 'Informe a quantidade.';
                                  }
                                  if (parsed == null) {
                                    return 'Informe um número válido.';
                                  }
                                  if (_type == 'ajuste' && parsed < 0) {
                                    return 'O novo estoque não pode ser negativo.';
                                  }
                                  if (_type != 'ajuste' && parsed <= 0) {
                                    return 'Informe uma quantidade maior que zero.';
                                  }
                                  return null;
                                },
                              ),
                              if (_type == 'entrada')
                                TextFormField(
                                  controller: _unitCost,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                                  decoration: const InputDecoration(
                                    labelText: 'Custo unitário (opcional)',
                                    prefixText: 'R\$ ',
                                  ),
                                  validator: (value) {
                                    if (value == null || value.trim().isEmpty) {
                                      return null;
                                    }
                                    final parsed = double.tryParse(
                                      value.replaceAll(',', '.'),
                                    );
                                    if (parsed == null) {
                                      return 'Informe um número válido.';
                                    }
                                    if (parsed < 0) {
                                      return 'O custo não pode ser negativo.';
                                    }
                                    return null;
                                  },
                                ),
                            ];
                            if (fields.length == 1 ||
                                constraints.maxWidth < 640) {
                              return Column(
                                children: [
                                  for (var i = 0; i < fields.length; i++) ...[
                                    fields[i],
                                    if (i < fields.length - 1)
                                      const SizedBox(height: 12),
                                  ],
                                ],
                              );
                            }
                            return Row(
                              children: [
                                Expanded(child: fields.first),
                                const SizedBox(width: 12),
                                Expanded(child: fields.last),
                              ],
                            );
                          },
                        ),
                        if (_exceedsStock) ...[
                          const SizedBox(height: 12),
                          _StockError(product: _selectedProduct!),
                        ],
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _reason,
                          onChanged: (_) => setState(() {}),
                          maxLines: 2,
                          decoration: InputDecoration(
                            labelText: _type == 'ajuste' &&
                                    _parsedQuantity <
                                        _selectedProduct!.currentStock
                                ? 'Justificativa (obrigatória)'
                                : 'Observação (opcional)',
                            hintText:
                                'Ex.: Compra do fornecedor, venda ou correção de contagem',
                          ),
                          validator: (_) => _requiresAdjustmentReason
                              ? 'Informe uma justificativa para reduzir o estoque.'
                              : null,
                        ),
                        if (_requiresAdjustmentReason) ...[
                          const SizedBox(height: 12),
                          const AlertCard(
                            title: 'Justificativa necessária',
                            message:
                                'Explique o motivo da redução para manter a auditoria do estoque.',
                            icon: Icons.info_outline,
                            tone: AlertTone.warning,
                          ),
                        ],
                        const SizedBox(height: 18),
                        if (_quantity.text.trim().isNotEmpty) ...[
                          _MovementSummary(
                            product: _selectedProduct!,
                            type: _type,
                            quantity: _parsedQuantity,
                            hasError: _exceedsStock ||
                                (_parsedQuantity <= 0 && _type != 'ajuste') ||
                                (_parsedQuantity < 0 && _type == 'ajuste'),
                          ),
                          const SizedBox(height: 16),
                        ],
                        Align(
                          alignment: Alignment.centerRight,
                          child: SizedBox(
                            width: mobile ? double.infinity : null,
                            child: PrimaryActionButton(
                              key: const Key('stock-submit-button'),
                              onPressed:
                                  _exceedsStock || _requiresAdjustmentReason
                                      ? null
                                      : _save,
                              loading: _saving,
                              icon: _type == 'entrada'
                                  ? Icons.add_circle_outline
                                  : _type == 'saida'
                                      ? Icons.remove_circle_outline
                                      : Icons.tune_rounded,
                              label: _buttonLabel,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 28),
          const SectionHeader(
            title: 'Histórico recente',
            subtitle: 'Últimas entradas, saídas e ajustes registrados.',
          ),
          const SizedBox(height: 12),
          AsyncValueView(
            value: movements,
            onRetry: () async {
              final _ = await ref.refresh(recentMovementsProvider.future);
            },
            data: (items) {
              if (items.isEmpty) {
                return const Card(
                  margin: EdgeInsets.zero,
                  child: EmptyState(
                    icon: Icons.history_rounded,
                    title: 'Nenhuma movimentação ainda',
                    message:
                        'Seu histórico de entradas, saídas e ajustes aparecerá aqui.',
                  ),
                );
              }
              return Card(
                margin: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (var index = 0; index < items.length; index++) ...[
                      if (index > 0) const Divider(height: 1),
                      _MovementHistoryRow(item: items[index]),
                    ],
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  String get _buttonLabel => switch (_type) {
        'entrada' => 'Registrar entrada',
        'saida' => 'Registrar saída',
        _ => 'Ajustar estoque',
      };

  void _syncSelection(List<Product> items) {
    final preferredId = _selectedProduct?.id ?? widget.initialProductId;
    _selectedProduct = items.cast<Product?>().firstWhere(
          (product) => product?.id == preferredId,
          orElse: () => items.first,
        );
  }

  Future<void> _save() async {
    if (_saving) return;
    final user = ref.read(authControllerProvider).user;
    final companyId = user?.companyId;
    final product = _selectedProduct;
    if (user == null || companyId == null || product == null) return;
    if (_formKey.currentState?.validate() != true) return;
    if (_parsedQuantity <= 0 && _type != 'ajuste') {
      _showMessage('Informe uma quantidade maior que zero.');
      return;
    }
    if (_type == 'ajuste' && _parsedQuantity < 0) {
      _showMessage('O novo estoque não pode ser negativo.');
      return;
    }
    if (_exceedsStock) {
      _showMessage(
        'Estoque insuficiente. Você tem apenas ${product.currentStock} ${product.unit}.',
      );
      return;
    }
    if (_requiresAdjustmentReason) {
      _showMessage('Informe uma justificativa para reduzir o estoque.');
      return;
    }

    if (_type == 'ajuste' && _parsedQuantity < product.currentStock) {
      final confirmed = await _confirmSensitiveAdjustment(product);
      if (!confirmed || !mounted) return;
    }

    setState(() => _saving = true);
    try {
      await ref.read(stockServiceProvider).registerMovement(
            companyId: companyId,
            productId: product.id,
            type: _type,
            quantity: _parsedQuantity,
            userId: user.id,
            reason: _reason.text.trim(),
            unitCost: double.tryParse(_unitCost.text.replaceAll(',', '.')),
          );
      _quantity.clear();
      _unitCost.clear();
      _reason.clear();
      ref.invalidate(productsProvider);
      ref.invalidate(activeProductsProvider);
      ref.invalidate(lowStockProductsProvider);
      ref.invalidate(recentMovementsProvider);
      ref.invalidate(dashboardSummaryProvider);
      if (mounted) _showMessage('Movimentação registrada com sucesso.');
    } on AppException catch (error) {
      if (mounted) _showMessage(error.message);
    } catch (_) {
      if (mounted) {
        _showMessage(
          'Não foi possível registrar a movimentação. Tente novamente.',
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<bool> _confirmSensitiveAdjustment(Product product) async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Confirmar redução de estoque?'),
            content: Text(
              'O saldo de ${product.name} será alterado de '
              '${product.currentStock} para $_parsedQuantity ${product.unit}.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Confirmar ajuste'),
              ),
            ],
          ),
        ) ??
        false;
  }

  void _showMessage(String message) {
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}

class _StepTitle extends StatelessWidget {
  const _StepTitle({required this.number, required this.title});
  final int number;
  final String title;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          CircleAvatar(
            radius: 14,
            backgroundColor: Theme.of(context).colorScheme.primary,
            foregroundColor: Colors.white,
            child: Text(
              '$number',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 10),
          Text(title, style: Theme.of(context).textTheme.titleMedium),
        ],
      );
}

class _CurrentStock extends StatelessWidget {
  const _CurrentStock({required this.product});
  final Product product;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Theme.of(context)
              .colorScheme
              .primaryContainer
              .withValues(alpha: .55),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(
              Icons.warehouse_outlined,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(width: 10),
            const Text('Estoque atual'),
            const Spacer(),
            Text(
              '${product.currentStock} ${product.unit}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ],
        ),
      );
}

class _StockError extends StatelessWidget {
  const _StockError({required this.product});
  final Product product;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.errorContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(
              Icons.error_outline,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Estoque insuficiente. Você tem apenas ${product.currentStock} ${product.unit}.',
              ),
            ),
          ],
        ),
      );
}

class _MovementSummary extends StatelessWidget {
  const _MovementSummary({
    required this.product,
    required this.type,
    required this.quantity,
    required this.hasError,
  });

  final Product product;
  final String type;
  final double quantity;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    final label = switch (type) {
      'entrada' => 'entrada',
      'saida' => 'saída',
      _ => 'ajuste',
    };
    return AlertCard(
      title: 'Confira antes de registrar',
      message: type == 'ajuste'
          ? 'Você está ajustando o saldo de ${product.name} para $quantity ${product.unit}.'
          : 'Você está registrando $quantity ${product.unit} de $label para ${product.name}.',
      icon: hasError ? Icons.error_outline : Icons.fact_check_outlined,
      tone: hasError ? AlertTone.danger : AlertTone.info,
    );
  }
}

class _MovementHistoryRow extends StatelessWidget {
  const _MovementHistoryRow({required this.item});

  final StockMovement item;

  @override
  Widget build(BuildContext context) {
    final (label, icon, color, signal) = switch (item.type) {
      'entrada' => (
          'Entrada',
          Icons.south_west_rounded,
          const Color(0xff157347),
          '+',
        ),
      'saida' => (
          'Saída',
          Icons.north_east_rounded,
          const Color(0xffc13c35),
          '−',
        ),
      _ => (
          'Ajuste',
          Icons.tune_rounded,
          const Color(0xff296a8a),
          '',
        ),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
      child: Row(
        children: [
          CircleAvatar(
            radius: 19,
            backgroundColor: color.withValues(alpha: .09),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.productName ?? 'Produto',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  '${dateTimeFormatter.format(item.created)} • ${item.reason?.isNotEmpty == true ? item.reason : 'Sem observação'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(label, style: TextStyle(color: color, fontSize: 12)),
              Text(
                '$signal${item.quantity}',
                style: TextStyle(color: color, fontWeight: FontWeight.w800),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
