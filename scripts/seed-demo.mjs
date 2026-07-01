import { readFile } from 'node:fs/promises';

const baseUrl = process.env.POCKETBASE_URL ?? 'http://127.0.0.1:8090';
const adminEmail = process.env.PB_ADMIN_EMAIL;
const adminPassword = process.env.PB_ADMIN_PASSWORD;

const demoEmail = 'demo@mercadonapalma.com';
const demoPassword = 'demo123';
const companyName = 'Mercadinho São José';

if (!adminEmail || !adminPassword) {
  console.error('Informe PB_ADMIN_EMAIL e PB_ADMIN_PASSWORD.');
  process.exit(1);
}

async function request(path, options = {}) {
  const response = await fetch(`${baseUrl}${path}`, {
    ...options,
    headers: {
      'Content-Type': 'application/json',
      ...(options.token ? { Authorization: `Bearer ${options.token}` } : {}),
      ...(options.headers ?? {}),
    },
  });
  const text = await response.text();
  const body = text ? JSON.parse(text) : null;

  if (!response.ok) {
    const details = body?.data ? ` ${JSON.stringify(body.data)}` : '';
    throw new Error(`${options.method ?? 'GET'} ${path}: ${response.status} ${body?.message ?? response.statusText}${details}`);
  }
  return body;
}

function filterValue(value) {
  return String(value).replaceAll('\\', '\\\\').replaceAll('"', '\\"');
}

async function adminAuth() {
  const auth = await request('/api/admins/auth-with-password', {
    method: 'POST',
    body: JSON.stringify({
      identity: adminEmail,
      password: adminPassword,
    }),
  });
  return auth.token;
}

async function importSchema(adminToken) {
  const schema = JSON.parse(await readFile('pocketbase/pb_schema.json', 'utf8'));
  await request('/api/collections/import', {
    method: 'PUT',
    token: adminToken,
    body: JSON.stringify({ collections: schema, deleteMissing: false }),
  });
}

async function firstRecord(collection, filter, token) {
  const query = new URLSearchParams({ page: '1', perPage: '1', filter });
  const result = await request(`/api/collections/${collection}/records?${query}`, { token });
  return result.items[0] ?? null;
}

async function fullList(collection, filter, token) {
  const items = [];
  let page = 1;

  while (true) {
    const query = new URLSearchParams({
      page: String(page),
      perPage: '100',
      filter,
    });
    const result = await request(`/api/collections/${collection}/records?${query}`, { token });
    items.push(...result.items);
    if (page >= result.totalPages) return items;
    page += 1;
  }
}

async function deleteRecords(collection, records, token) {
  for (const record of records) {
    await request(`/api/collections/${collection}/records/${record.id}`, {
      method: 'DELETE',
      token,
    });
  }
}

async function ensureCompanyAndUser(adminToken) {
  let user = await firstRecord(
    'users',
    `email = "${filterValue(demoEmail)}"`,
    adminToken,
  );

  if (!user) {
    user = await request('/api/collections/users/records', {
      method: 'POST',
      token: adminToken,
      body: JSON.stringify({
        email: demoEmail,
        password: demoPassword,
        passwordConfirm: demoPassword,
        name: 'Usuário Demo',
        role: 'owner',
        active: true,
      }),
    });
  } else {
    user = await request(`/api/collections/users/records/${user.id}`, {
      method: 'PATCH',
      token: adminToken,
      body: JSON.stringify({
        email: demoEmail,
        password: demoPassword,
        passwordConfirm: demoPassword,
        name: 'Usuário Demo',
        role: 'owner',
        active: true,
      }),
    });
  }

  let company = await firstRecord(
    'companies',
    `name = "${filterValue(companyName)}"`,
    adminToken,
  );

  const companyBody = {
    name: companyName,
    document: '00.000.000/0001-00',
    phone: '(92) 99999-0000',
    city: 'Manaus',
    owner: user.id,
    active: true,
    plan: 'starter',
  };

  if (!company) {
    company = await request('/api/collections/companies/records', {
      method: 'POST',
      token: adminToken,
      body: JSON.stringify(companyBody),
    });
  } else {
    company = await request(`/api/collections/companies/records/${company.id}`, {
      method: 'PATCH',
      token: adminToken,
      body: JSON.stringify(companyBody),
    });
  }

  user = await request(`/api/collections/users/records/${user.id}`, {
    method: 'PATCH',
    token: adminToken,
    body: JSON.stringify({ company: company.id, role: 'owner', active: true }),
  });

  return { company, user };
}

async function authDemo() {
  const auth = await request('/api/collections/users/auth-with-password', {
    method: 'POST',
    body: JSON.stringify({ identity: demoEmail, password: demoPassword }),
  });
  return auth.token;
}

async function resetDemoData(companyId, adminToken) {
  const companyFilter = `company = "${filterValue(companyId)}"`;
  const movements = await fullList('stock_movements', companyFilter, adminToken);
  await deleteRecords('stock_movements', movements, adminToken);

  const products = await fullList('products', companyFilter, adminToken);
  await deleteRecords('products', products, adminToken);
}

async function createProduct(product, token) {
  return request('/api/collections/products/records', {
    method: 'POST',
    token,
    body: JSON.stringify(product),
  });
}

async function createMovement(movement, token) {
  return request('/api/mercado/stock-movements', {
    method: 'POST',
    token,
    body: JSON.stringify({
      ...movement,
      total_value: movement.unit_cost
        ? Number((movement.unit_cost * movement.quantity).toFixed(2))
        : undefined,
    }),
  });
}

async function seedProductsAndMovements(company, user, demoToken) {
  const productsInput = [
    ['arroz', 'Arroz Branco 5kg', '7891000000011', 'Mercearia', 21.9, 29.9, 5, 'un'],
    ['feijao', 'Feijão Carioca 1kg', '7891000000028', 'Mercearia', 6.4, 9.49, 5, 'un'],
    ['cafe', 'Café Torrado 500g', '7891000000035', 'Café da manhã', 13.5, 18.9, 4, 'un'],
    ['acucar', 'Açúcar Cristal 1kg', '7891000000042', 'Mercearia', 3.1, 4.99, 5, 'un'],
    ['oleo', 'Óleo de Soja 900ml', '7891000000059', 'Mercearia', 5.8, 8.49, 5, 'un'],
    ['leite', 'Leite Integral 1L', '7891000000066', 'Laticínios', 4.2, 6.29, 10, 'un'],
    ['sabao', 'Sabão em Pó 800g', '7891000000073', 'Limpeza', 7.9, 11.99, 3, 'un'],
    ['macarrao', 'Macarrão Espaguete 500g', '7891000000080', 'Mercearia', 2.7, 4.59, 8, 'un'],
  ];

  const products = {};
  for (const [key, name, barcode, category, costPrice, salePrice, minStock, unit] of productsInput) {
    products[key] = await createProduct({
      company: company.id,
      name,
      barcode,
      category,
      cost_price: costPrice,
      sale_price: salePrice,
      current_stock: 0,
      min_stock: minStock,
      unit,
      active: true,
    }, demoToken);
  }

  const movements = [
    ['arroz', 'entrada', 29, 'Compra semanal', 21.9],
    ['arroz', 'saida', 12, 'Vendas do dia', null],
    ['arroz', 'entrada', 4, 'Reposição rápida', 21.9],
    ['arroz', 'saida', 4, 'Vendas no balcão', null],
    ['feijao', 'entrada', 24, 'Compra semanal', 6.4],
    ['feijao', 'saida', 8, 'Vendas do dia', null],
    ['cafe', 'entrada', 14, 'Compra semanal', 13.5],
    ['cafe', 'saida', 5, 'Vendas do dia', null],
    ['acucar', 'entrada', 19, 'Compra semanal', 3.1],
    ['acucar', 'saida', 6, 'Vendas do dia', null],
    ['oleo', 'entrada', 11, 'Compra semanal', 5.8],
    ['oleo', 'saida', 9, 'Vendas do dia', null],
    ['leite', 'entrada', 39, 'Entrega do fornecedor', 4.2],
    ['leite', 'saida', 18, 'Vendas do dia', null],
    ['leite', 'entrada', 6, 'Reposição de gôndola', 4.2],
    ['leite', 'saida', 6, 'Vendas no balcão', null],
    ['sabao', 'entrada', 9, 'Compra quinzenal', 7.9],
    ['sabao', 'saida', 8, 'Vendas do dia', null],
    ['macarrao', 'entrada', 34, 'Compra semanal', 2.7],
    ['macarrao', 'saida', 10, 'Vendas do dia', null],
  ];

  for (const [productKey, type, quantity, reason, unitCost] of movements) {
    await createMovement({
      company: company.id,
      product: products[productKey].id,
      type,
      quantity,
      reason,
      unit_cost: unitCost,
      created_by: user.id,
    }, demoToken);
  }
}

async function main() {
  const adminToken = await adminAuth();
  await importSchema(adminToken);
  const { company, user } = await ensureCompanyAndUser(adminToken);
  await resetDemoData(company.id, adminToken);

  const demoToken = await authDemo();
  await seedProductsAndMovements(company, user, demoToken);

  console.log('Demo criada com sucesso.');
  console.log(`Empresa: ${companyName}`);
  console.log(`Login: ${demoEmail}`);
  console.log(`Senha: ${demoPassword}`);
}

main().catch((error) => {
  console.error(error.message);
  process.exit(1);
});
