'use strict';

function clean(value, max) {
  return String(value || '')
    .replace(/[\u0000-\u001f\u007f]/g, ' ')
    .replace(/\s+/g, ' ')
    .trim()
    .slice(0, max);
}

function validateProduct(dao, record, recordId) {
  const name = clean(record.get('name'), 160);
  const barcode = clean(record.get('barcode'), 64);
  const category = clean(record.get('category'), 80);
  if (!name) throw new BadRequestError('Informe o nome do produto.');

  for (const field of ['cost_price', 'sale_price', 'min_stock']) {
    const value = Number(record.get(field) || 0);
    if (!Number.isFinite(value) || value < 0) {
      throw new BadRequestError('Preços e estoque mínimo não podem ser negativos.');
    }
  }

  if (barcode) {
    try {
      const duplicate = dao.findFirstRecordByFilter(
        'products',
        'company = {:company} && barcode = {:barcode} && id != {:id}',
        { company: record.get('company'), barcode, id: recordId || '' },
      );
      if (duplicate) {
        throw new BadRequestError('Este código de barras já está em uso neste mercado.');
      }
    } catch (error) {
      if (String(error).includes('código de barras')) throw error;
      // Registro não encontrado: o código está disponível.
    }
  }

  record.set('name', name);
  record.set('barcode', barcode);
  record.set('category', category);
}

module.exports = { clean, validateProduct };
