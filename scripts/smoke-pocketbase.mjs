import { readFile } from 'node:fs/promises';

const baseUrl = process.env.POCKETBASE_URL ?? 'http://127.0.0.1:8090';
const adminEmail = process.env.PB_ADMIN_EMAIL;
const adminPassword = process.env.PB_ADMIN_PASSWORD;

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
    const message = body?.message ?? response.statusText;
    const details = body?.data ? ` ${JSON.stringify(body.data)}` : '';
    throw new Error(`${options.method ?? 'GET'} ${path} failed: ${response.status} ${message}${details}`);
  }
  return body;
}

async function ensureAdmin() {
  try {
    const auth = await request('/api/admins/auth-with-password', {
      method: 'POST',
      body: JSON.stringify({
        identity: adminEmail,
        password: adminPassword,
      }),
    });
    return auth.token;
  } catch {
    await request('/api/admins', {
      method: 'POST',
      body: JSON.stringify({
        email: adminEmail,
        password: adminPassword,
        passwordConfirm: adminPassword,
      }),
    });

    const auth = await request('/api/admins/auth-with-password', {
      method: 'POST',
      body: JSON.stringify({
        identity: adminEmail,
        password: adminPassword,
      }),
    });
    return auth.token;
  }
}

async function importSchema(adminToken) {
  const schema = JSON.parse(await readFile('pocketbase/pb_schema.json', 'utf8'));
  await request('/api/collections/import', {
    method: 'PUT',
    token: adminToken,
    body: JSON.stringify({ collections: schema, deleteMissing: false }),
  });
}

async function createTenant(prefix) {
  const email = `${prefix}@mercadonapalma.local`;
  const password = 'Senha123456!';
  const user = await request('/api/collections/users/records', {
    method: 'POST',
    body: JSON.stringify({
      email,
      password,
      passwordConfirm: password,
      name: `Owner ${prefix}`,
      role: 'owner',
      active: true,
    }),
  });

  const auth = await request('/api/collections/users/auth-with-password', {
    method: 'POST',
    body: JSON.stringify({ identity: email, password }),
  });

  const company = await request('/api/collections/companies/records', {
    method: 'POST',
    token: auth.token,
    body: JSON.stringify({
      name: `Mercado ${prefix}`,
      owner: user.id,
      active: true,
      plan: 'free',
    }),
  });

  const updatedUser = await request(`/api/collections/users/records/${user.id}`, {
    method: 'PATCH',
    token: auth.token,
    body: JSON.stringify({ company: company.id, role: 'owner', active: true }),
  });

  const login = await request('/api/collections/users/auth-with-password', {
    method: 'POST',
    body: JSON.stringify({ identity: email, password }),
  });

  return { token: login.token, user: updatedUser, company };
}

async function main() {
  if (!adminEmail || !adminPassword) {
    throw new Error('Defina PB_ADMIN_EMAIL e PB_ADMIN_PASSWORD para executar o smoke test.');
  }
  const runId = `${Date.now()}`;
  const adminToken = await ensureAdmin();
  await importSchema(adminToken);

  const tenantA = await createTenant(`owner-a-${runId}`);
  const tenantB = await createTenant(`owner-b-${runId}`);

  if (tenantA.user.company !== tenantA.company.id) {
    throw new Error('Owner A não ficou vinculado à própria empresa.');
  }

  const product = await request('/api/collections/products/records', {
    method: 'POST',
    token: tenantA.token,
    body: JSON.stringify({
      company: tenantA.company.id,
      name: 'Arroz 5kg',
      barcode: `789${runId}`,
      category: 'Mercearia',
      cost_price: 20,
      sale_price: 28,
      current_stock: 99,
      min_stock: 3,
      unit: 'un',
      active: true,
    }),
  });

  if (product.company !== tenantA.company.id) {
    throw new Error('Produto não foi criado com company da empresa A.');
  }
  if (product.current_stock !== 0) {
    throw new Error('Produto não iniciou com estoque zero.');
  }

  const tenantBProducts = await request('/api/collections/products/records', {
    token: tenantB.token,
  });
  if (tenantBProducts.items.some((item) => item.id === product.id)) {
    throw new Error('Tenant B conseguiu listar produto da empresa A.');
  }

  await request('/api/collections/products/records', {
    method: 'POST',
    token: tenantB.token,
    body: JSON.stringify({
      company: tenantA.company.id,
      name: 'Produto invasor',
      cost_price: 1,
      sale_price: 2,
      current_stock: 1,
      min_stock: 1,
      unit: 'un',
      active: true,
    }),
  }).then(
    () => {
      throw new Error('Tenant B criou produto na empresa A.');
    },
    () => undefined,
  );

  await request('/api/mercado/stock-movements', {
    method: 'POST',
    token: tenantA.token,
    body: JSON.stringify({
      company: tenantA.company.id,
      product: product.id,
      type: 'entrada',
      quantity: 15,
      reason: 'Compra',
      unit_cost: 20,
      created_by: tenantA.user.id,
    }),
  });

  let updatedProduct = await request(`/api/collections/products/records/${product.id}`, {
    token: tenantA.token,
  });
  if (updatedProduct.current_stock !== 15) {
    throw new Error(`Entrada não aumentou estoque para 15. Atual: ${updatedProduct.current_stock}`);
  }

  await request('/api/mercado/stock-movements', {
    method: 'POST',
    token: tenantA.token,
    body: JSON.stringify({
      company: tenantA.company.id,
      product: product.id,
      type: 'saida',
      quantity: 4,
      reason: 'Venda',
      created_by: tenantA.user.id,
    }),
  });

  updatedProduct = await request(`/api/collections/products/records/${product.id}`, {
    token: tenantA.token,
  });
  if (updatedProduct.current_stock !== 11) {
    throw new Error(`Saída não diminuiu estoque para 11. Atual: ${updatedProduct.current_stock}`);
  }

  await request('/api/mercado/stock-movements', {
    method: 'POST',
    token: tenantA.token,
    body: JSON.stringify({
      company: tenantA.company.id,
      product: product.id,
      type: 'saida',
      quantity: 999,
      reason: 'Teste negativo',
      created_by: tenantA.user.id,
    }),
  }).then(
    () => {
      throw new Error('Saída maior que estoque foi aceita.');
    },
    () => undefined,
  );

  await request(`/api/collections/products/records/${product.id}`, {
    method: 'PATCH',
    token: tenantA.token,
    body: JSON.stringify({ current_stock: 99 }),
  }).then(
    () => {
      throw new Error('Alteração direta de estoque no produto foi aceita.');
    },
    () => undefined,
  );

  const movements = await request('/api/collections/stock_movements/records', {
    token: tenantA.token,
  });
  if (movements.items.length < 2) {
    throw new Error('Histórico de movimentações não foi gravado.');
  }

  console.log('Smoke PocketBase OK');
}

main().catch((error) => {
  console.error(error.message);
  process.exit(1);
});
