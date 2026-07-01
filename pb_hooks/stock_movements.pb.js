// Endpoint exclusivo para movimentações. Saldo, histórico e auditoria são
// persistidos na mesma transação SQLite, eliminando atualizações parciais.
routerAdd('POST', '/api/mercado/stock-movements', (c) => {
  const info = $apis.requestInfo(c);
  const auth = info.authRecord;
  if (!auth || auth.get('active') !== true) {
    throw new UnauthorizedError('Autenticação obrigatória.');
  }
  if (!['owner', 'manager', 'employee'].includes(auth.get('role'))) {
    throw new ForbiddenError('Seu perfil permite apenas consulta.');
  }

  const data = info.data || {};
  const companyId = String(auth.get('company') || '');
  const requestedCompany = String(data.company || '');
  const productId = String(data.product || '');
  const type = String(data.type || '');
  const quantity = Number(data.quantity);
  const unitCost = data.unit_cost === null || data.unit_cost === undefined || data.unit_cost === ''
    ? null
    : Number(data.unit_cost);
  const reason = String(data.reason || '')
    .replace(/[\u0000-\u001f\u007f]/g, ' ')
    .replace(/\s+/g, ' ')
    .trim()
    .slice(0, 500);

  if (!companyId || (requestedCompany && requestedCompany !== companyId)) {
    throw new ForbiddenError('Mercado inválido para o usuário autenticado.');
  }
  if (!productId) throw new BadRequestError('Selecione um produto.');
  if (!['entrada', 'saida', 'ajuste'].includes(type)) {
    throw new BadRequestError('Tipo de movimentação inválido.');
  }
  if (!Number.isFinite(quantity) || (type === 'ajuste' ? quantity < 0 : quantity <= 0)) {
    throw new BadRequestError(
      type === 'ajuste' ? 'O novo estoque não pode ser negativo.' : 'Quantidade deve ser maior que zero.',
    );
  }
  if (unitCost !== null && (!Number.isFinite(unitCost) || unitCost < 0)) {
    throw new BadRequestError('O custo unitário não pode ser negativo.');
  }

  let response = null;
  $app.dao().runInTransaction((txDao) => {
    let product;
    try {
      product = txDao.findRecordById('products', productId);
    } catch (_) {
      throw new NotFoundError('Produto não encontrado.');
    }
    if (product.get('company') !== companyId) {
      throw new ForbiddenError('Produto não pertence ao mercado atual.');
    }
    if (product.get('active') !== true) {
      throw new BadRequestError('Produto inativo não pode receber movimentações.');
    }

    const company = txDao.findRecordById('companies', companyId);
    if (company.get('active') !== true) {
      throw new ForbiddenError('Mercado inativo.');
    }
    const previousStock = Number(product.get('current_stock') || 0);
    const resultingStock = type === 'entrada'
      ? previousStock + quantity
      : type === 'saida'
        ? previousStock - quantity
        : quantity; // Ajuste sempre define o saldo final.

    if (type === 'ajuste' && resultingStock < previousStock && !reason) {
      throw new BadRequestError('Informe uma justificativa para reduzir o estoque.');
    }
    if (resultingStock < 0 && company.get('allow_negative_stock') !== true) {
      throw new BadRequestError('Estoque insuficiente para esta saída.');
    }

    product.set('current_stock', resultingStock);
    txDao.saveRecord(product);

    const collection = txDao.findCollectionByNameOrId('stock_movements');
    const movement = new Record(collection);
    movement.set('company', companyId);
    movement.set('product', productId);
    movement.set('type', type);
    movement.set('quantity', quantity);
    movement.set('previous_stock', previousStock);
    movement.set('resulting_stock', resultingStock);
    movement.set('reason', reason);
    movement.set('unit_cost', unitCost);
    movement.set('total_value', unitCost === null ? null : unitCost * quantity);
    movement.set('created_by', auth.id);
    txDao.saveRecord(movement);

    const audit = require(`${__hooks}/lib/audit.js`);
    audit.write(txDao, {
      company: companyId,
      user: auth.id,
      action: `stock.${type}`,
      entityType: 'stock_movement',
      entityId: movement.id,
      metadata: {
        product: productId,
        type,
        quantity,
        previous_stock: previousStock,
        resulting_stock: resultingStock,
        unit_cost: unitCost,
        reason,
      },
    });

    response = {
      id: movement.id,
      product: productId,
      company: companyId,
      type,
      quantity,
      previous_stock: previousStock,
      resulting_stock: resultingStock,
    };
  });

  return c.json(201, response);
}, $apis.requireRecordAuth('users'));
