import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/app_exception.dart';
import '../../../shared/models/product.dart';
import '../../../shared/providers/auth_providers.dart';
import '../../../shared/providers/product_providers.dart';

class ProductFormPage extends ConsumerStatefulWidget {
  const ProductFormPage({this.productId, super.key});

  final String? productId;

  @override
  ConsumerState<ProductFormPage> createState() => _ProductFormPageState();
}

class _ProductFormPageState extends ConsumerState<ProductFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _barcode = TextEditingController();
  final _category = TextEditingController();
  final _costPrice = TextEditingController();
  final _salePrice = TextEditingController();
  final _minStock = TextEditingController();
  String _unit = 'un';
  bool _loading = false;
  Product? _product;

  bool get _editing => widget.productId != null;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!_editing) return;
    final product = await ref.read(productsRepositoryProvider).getById(
          widget.productId!,
        );
    if (!mounted) return;
    setState(() {
      _product = product;
      _name.text = product.name;
      _barcode.text = product.barcode ?? '';
      _category.text = product.category ?? '';
      _costPrice.text = product.costPrice.toString();
      _salePrice.text = product.salePrice.toString();
      _minStock.text = product.minStock.toString();
      _unit = product.unit;
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _barcode.dispose();
    _category.dispose();
    _costPrice.dispose();
    _salePrice.dispose();
    _minStock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDemo = ref.watch(
      authControllerProvider.select((state) => state.user?.isDemo == true),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(_editing ? 'Editar produto' : 'Cadastrar produto'),
        actions: [
          if (_editing)
            IconButton(
              tooltip: isDemo
                  ? 'A demo não permite desativar produtos'
                  : 'Desativar',
              onPressed: isDemo ? null : _deactivate,
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Form(
              key: _formKey,
              child: ListView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.all(
                  MediaQuery.sizeOf(context).width < 600 ? 16 : 20,
                ),
                children: [
                  Text(
                    _editing ? 'Dados do produto' : 'Novo produto',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _editing
                        ? 'O saldo atual só pode ser alterado por uma movimentação.'
                        : 'O produto será criado com estoque zero. Registre uma entrada para informar o saldo inicial.',
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: _name,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.name],
                    decoration: const InputDecoration(
                      labelText: 'Nome',
                      helperText: 'Campo obrigatório',
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Informe o nome do produto.'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _barcode,
                    textInputAction: TextInputAction.next,
                    keyboardType: TextInputType.number,
                    decoration:
                        const InputDecoration(labelText: 'Código de barras'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _category,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(labelText: 'Categoria'),
                  ),
                  const SizedBox(height: 12),
                  _numberField(_costPrice, 'Preço de custo'),
                  const SizedBox(height: 12),
                  _numberField(_salePrice, 'Preço de venda'),
                  const SizedBox(height: 12),
                  _numberField(_minStock, 'Estoque mínimo'),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _unit,
                    decoration: const InputDecoration(labelText: 'Unidade'),
                    items: const ['un', 'kg', 'g', 'l', 'ml', 'cx']
                        .map(
                          (unit) =>
                              DropdownMenuItem(value: unit, child: Text(unit)),
                        )
                        .toList(),
                    onChanged: (value) => setState(() => _unit = value ?? 'un'),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: _loading ? null : _save,
                    icon: _loading
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save_outlined),
                    label: Text(_loading ? 'Salvando...' : 'Salvar'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  TextFormField _numberField(
    TextEditingController controller,
    String label,
  ) {
    return TextFormField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textInputAction: TextInputAction.next,
      decoration: InputDecoration(labelText: label),
      validator: (value) {
        if (value == null || value.trim().isEmpty) return null;
        final number = double.tryParse(value.replaceAll(',', '.'));
        if (number == null) return 'Informe um número válido.';
        if (number < 0) return 'O valor não pode ser negativo.';
        return null;
      },
    );
  }

  Future<void> _save() async {
    if (_loading) return;
    final user = ref.read(authControllerProvider).user;
    final companyId = user?.companyId;
    if (companyId == null) return;
    if (_formKey.currentState?.validate() != true) return;

    setState(() => _loading = true);
    final product = Product(
      id: _product?.id ?? '',
      companyId: companyId,
      name: _name.text.trim(),
      barcode: _barcode.text.trim(),
      category: _category.text.trim(),
      costPrice: double.tryParse(_costPrice.text.replaceAll(',', '.')) ?? 0,
      salePrice: double.tryParse(_salePrice.text.replaceAll(',', '.')) ?? 0,
      currentStock: _product?.currentStock ?? 0,
      minStock: double.tryParse(_minStock.text.replaceAll(',', '.')) ?? 0,
      unit: _unit,
      active: true,
    );

    try {
      final repository = ref.read(productsRepositoryProvider);
      if (_editing) {
        await repository.update(product);
      } else {
        await repository.create(product);
      }
      ref.invalidate(productsProvider);
      ref.invalidate(activeProductsProvider);
      ref.invalidate(lowStockProductsProvider);
      if (mounted) {
        _showMessage(
          _editing
              ? 'Produto atualizado com sucesso.'
              : 'Produto cadastrado com sucesso.',
        );
        context.go('/products');
      }
    } on AppException catch (error) {
      if (mounted) {
        setState(() => _loading = false);
        _showMessage(error.message);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _loading = false);
        _showMessage(
          'Não foi possível salvar o produto. Confira os dados e tente novamente.',
        );
      }
    }
  }

  Future<void> _deactivate() async {
    if (_product == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Desativar produto?'),
        content: Text(
          '${_product!.name} deixará de aparecer nas operações de estoque.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Desativar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await ref.read(productsRepositoryProvider).deactivate(_product!.id);
      ref.invalidate(productsProvider);
      ref.invalidate(activeProductsProvider);
      if (mounted) context.go('/products');
    } on AppException catch (error) {
      if (mounted) {
        _showMessage(error.message);
      }
    }
  }

  void _showMessage(String message) {
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}
