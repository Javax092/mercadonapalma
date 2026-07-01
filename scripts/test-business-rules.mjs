import { readFile } from 'node:fs/promises';

const baseUrl = process.env.POCKETBASE_URL ?? 'http://127.0.0.1:8090';
const adminEmail = process.env.PB_ADMIN_EMAIL;
const adminPassword = process.env.PB_ADMIN_PASSWORD;

async function request(path, options = {}) {
  const response = await fetch(`${baseUrl}${path}`, {
    ...options,
    signal: AbortSignal.timeout(15000),
    headers: {
      'Content-Type': 'application/json',
      ...(options.token ? { Authorization: `Bearer ${options.token}` } : {}),
      ...(options.headers ?? {}),
    },
  });
  const text = await response.text();
  const body = text ? JSON.parse(text) : null;
  if (!response.ok) {
    const error = new Error(body?.message ?? response.statusText);
    error.status = response.status;
    error.body = body;
    throw error;
  }
  return body;
}

async function expectFailure(promise, message, status) {
  try {
    await promise;
  } catch (error) {
    if (status && error.status !== status) {
      throw new Error(`${message}: status ${error.status}, esperado ${status}`);
    }
    return error;
  }
  throw new Error(message);
}

async function adminAuth() {
  try {
    return (await request('/api/admins/auth-with-password', {
      method: 'POST',
      body: JSON.stringify({ identity: adminEmail, password: adminPassword }),
    })).token;
  } catch (_) {
    await request('/api/admins', {
      method: 'POST',
      body: JSON.stringify({
        email: adminEmail,
        password: adminPassword,
        passwordConfirm: adminPassword,
      }),
    });
    return (await request('/api/admins/auth-with-password', {
      method: 'POST',
      body: JSON.stringify({ identity: adminEmail, password: adminPassword }),
    })).token;
  }
}

async function createTenant(adminToken, suffix) {
  const email = `owner-${suffix}@mercadonapalma.local`;
  const password = 'Senha123456!';
  const user = await request('/api/collections/users/records', {
    method: 'POST',
    token: adminToken,
    body: JSON.stringify({
      email,
      password,
      passwordConfirm: password,
      name: `Owner ${suffix}`,
      role: 'owner',
      active: true,
    }),
  });
  let auth = await request('/api/collections/users/auth-with-password', {
    method: 'POST',
    body: JSON.stringify({ identity: email, password }),
  });
  const company = await request('/api/collections/companies/records', {
    method: 'POST',
    token: auth.token,
    body: JSON.stringify({
      name: `Mercado ${suffix}`,
      owner: user.id,
      active: true,
      plan: 'free',
    }),
  });
  await request(`/api/collections/users/records/${user.id}`, {
    method: 'PATCH',
    token: auth.token,
    body: JSON.stringify({ company: company.id, role: 'owner', active: true }),
  });
  auth = await request('/api/collections/users/auth-with-password', {
    method: 'POST',
    body: JSON.stringify({ identity: email, password }),
  });
  return { company, user: auth.record, token: auth.token };
}

async function createRoleUser(adminToken, companyId, role, suffix) {
  const email = `${role}-${suffix}@mercadonapalma.local`;
  const password = 'Senha123456!';
  const user = await request('/api/collections/users/records', {
    method: 'POST',
    token: adminToken,
    body: JSON.stringify({
      email,
      password,
      passwordConfirm: password,
      name: `${role} ${suffix}`,
      company: companyId,
      role,
      active: true,
    }),
  });
  const auth = await request('/api/collections/users/auth-with-password', {
    method: 'POST',
    body: JSON.stringify({ identity: email, password }),
  });
  return { user, token: auth.token };
}

function productBody(companyId, name, barcode) {
  return {
    company: companyId,
    name,
    barcode,
    category: 'Teste',
    cost_price: 10,
    sale_price: 15,
    current_stock: 999,
    min_stock: 2,
    unit: 'un',
    active: true,
  };
}

async function main() {
  if (!adminEmail || !adminPassword) {
    throw new Error('Defina PB_ADMIN_EMAIL e PB_ADMIN_PASSWORD para executar os testes.');
  }
  const runId = Date.now().toString();
  console.log('1/8 Autenticando administrador');
  const adminToken = await adminAuth();
  const schema = JSON.parse(await readFile('pocketbase/pb_schema.json', 'utf8'));
  console.log('2/8 Aplicando schema');
  await request('/api/collections/import', {
    method: 'PUT',
    token: adminToken,
    body: JSON.stringify({ collections: schema, deleteMissing: false }),
  });

  console.log('3/8 Criando tenants');
  const tenantA = await createTenant(adminToken, `rules-a-${runId}`);
  const tenantB = await createTenant(adminToken, `rules-b-${runId}`);

  console.log('4/8 Validando produtos e isolamento');
  const product = await request('/api/collections/products/records', {
    method: 'POST',
    token: tenantA.token,
    body: JSON.stringify(productBody(tenantA.company.id, 'Produto principal', `BAR-${runId}`)),
  });
  if (product.current_stock !== 0) throw new Error('Produto não iniciou com saldo zero.');

  await expectFailure(
    request('/api/collections/products/records', {
      method: 'POST',
      token: tenantA.token,
      body: JSON.stringify(productBody(tenantA.company.id, 'Duplicado', `BAR-${runId}`)),
    }),
    'Código de barras duplicado no mesmo mercado foi aceito.',
    400,
  );
  await request('/api/collections/products/records', {
    method: 'POST',
    token: tenantB.token,
    body: JSON.stringify(productBody(tenantB.company.id, 'Código compartilhado', `BAR-${runId}`)),
  });

  await expectFailure(
    request(`/api/collections/products/records/${product.id}`, { token: tenantB.token }),
    'Tenant B acessou produto do tenant A.',
    404,
  );
  await expectFailure(
    request('/api/collections/products/records', {
      method: 'POST',
      token: tenantB.token,
      body: JSON.stringify(productBody(tenantA.company.id, 'Invasor', `INV-${runId}`)),
    }),
    'Tenant B criou produto no tenant A.',
    400,
  );

  console.log('5/8 Validando estoque e concorrência');
  await request('/api/mercado/stock-movements', {
    method: 'POST',
    token: tenantA.token,
    body: JSON.stringify({
      company: tenantA.company.id,
      product: product.id,
      type: 'entrada',
      quantity: 10,
      reason: 'Compra',
      unit_cost: 10,
    }),
  });
  await request('/api/mercado/stock-movements', {
    method: 'POST',
    token: tenantA.token,
    body: JSON.stringify({
      company: tenantA.company.id,
      product: product.id,
      type: 'saida',
      quantity: 4,
      reason: 'Venda',
    }),
  });
  let current = await request(`/api/collections/products/records/${product.id}`, {
    token: tenantA.token,
  });
  if (current.current_stock !== 6) throw new Error('Entrada/saída calculou saldo incorreto.');

  await expectFailure(
    request('/api/mercado/stock-movements', {
      method: 'POST',
      token: tenantA.token,
      body: JSON.stringify({
        company: tenantA.company.id,
        product: product.id,
        type: 'saida',
        quantity: 99,
        reason: 'Venda inválida',
      }),
    }),
    'Saída maior que o estoque foi aceita.',
    400,
  );

  const concurrent = await Promise.allSettled([
    request('/api/mercado/stock-movements', {
      method: 'POST',
      token: tenantA.token,
      body: JSON.stringify({ company: tenantA.company.id, product: product.id, type: 'saida', quantity: 4 }),
    }),
    request('/api/mercado/stock-movements', {
      method: 'POST',
      token: tenantA.token,
      body: JSON.stringify({ company: tenantA.company.id, product: product.id, type: 'saida', quantity: 4 }),
    }),
  ]);
  if (concurrent.filter((item) => item.status === 'fulfilled').length !== 1) {
    throw new Error('Movimentações concorrentes produziram resultado inconsistente.');
  }
  current = await request(`/api/collections/products/records/${product.id}`, {
    token: tenantA.token,
  });
  if (current.current_stock !== 2) throw new Error('Saldo concorrente deveria ser 2.');

  await expectFailure(
    request('/api/mercado/stock-movements', {
      method: 'POST',
      token: tenantA.token,
      body: JSON.stringify({ company: tenantA.company.id, product: product.id, type: 'ajuste', quantity: 1 }),
    }),
    'Ajuste redutor sem justificativa foi aceito.',
    400,
  );
  await request('/api/mercado/stock-movements', {
    method: 'POST',
    token: tenantA.token,
    body: JSON.stringify({
      company: tenantA.company.id,
      product: product.id,
      type: 'ajuste',
      quantity: 1,
      reason: 'Contagem física',
    }),
  });

  await expectFailure(
    request('/api/collections/stock_movements/records', {
      method: 'POST',
      token: tenantA.token,
      body: JSON.stringify({ company: tenantA.company.id, product: product.id, type: 'entrada', quantity: 1 }),
    }),
    'Endpoint CRUD direto de movimentação foi aceito.',
    403,
  );
  await expectFailure(
    request(`/api/collections/products/records/${product.id}`, {
      method: 'PATCH',
      token: tenantA.token,
      body: JSON.stringify({ current_stock: 999 }),
    }),
    'Alteração direta de saldo foi aceita.',
    403,
  );

  console.log('6/8 Validando papéis e configurações');
  const operator = await createRoleUser(adminToken, tenantA.company.id, 'employee', runId);
  await request('/api/mercado/stock-movements', {
    method: 'POST',
    token: operator.token,
    body: JSON.stringify({ company: tenantA.company.id, product: product.id, type: 'entrada', quantity: 1 }),
  });
  const viewer = await createRoleUser(adminToken, tenantA.company.id, 'viewer', runId);
  await expectFailure(
    request('/api/mercado/stock-movements', {
      method: 'POST',
      token: viewer.token,
      body: JSON.stringify({ company: tenantA.company.id, product: product.id, type: 'entrada', quantity: 1 }),
    }),
    'Viewer conseguiu movimentar estoque.',
    403,
  );

  const manager = await createRoleUser(adminToken, tenantA.company.id, 'manager', runId);
  await expectFailure(
    request(`/api/collections/products/records/${product.id}`, {
      method: 'PATCH',
      token: manager.token,
      body: JSON.stringify({ active: false }),
    }),
    'Manager conseguiu inativar produto.',
    403,
  );
  await expectFailure(
    request(`/api/collections/companies/records/${tenantA.company.id}`, {
      method: 'PATCH',
      token: operator.token,
      body: JSON.stringify({ default_min_stock: 5 }),
    }),
    'Operador conseguiu alterar configurações.',
  );
  await request(`/api/collections/companies/records/${tenantA.company.id}`, {
    method: 'PATCH',
    token: tenantA.token,
    body: JSON.stringify({ default_min_stock: 5 }),
  });

  console.log('7/8 Validando relatórios e auditoria');
  const movements = await request('/api/collections/stock_movements/records?sort=-created', {
    token: tenantA.token,
  });
  if (!movements.items.length) throw new Error('Histórico não foi gravado.');
  if (movements.items.some((item) => item.company !== tenantA.company.id)) {
    throw new Error('Relatório retornou dados de outro tenant.');
  }
  if (movements.items.some((item) => item.previous_stock === undefined || item.resulting_stock === undefined)) {
    throw new Error('Movimentação sem saldo anterior/posterior.');
  }

  const audits = await request('/api/collections/audit_logs/records?sort=-created', {
    token: tenantA.token,
  });
  const actions = new Set(audits.items.map((item) => item.action));
  for (const action of ['product.create', 'stock.entrada', 'stock.saida', 'stock.ajuste', 'settings.update']) {
    if (!actions.has(action)) throw new Error(`Auditoria ausente para ${action}.`);
  }
  const tenantBAudits = await request('/api/collections/audit_logs/records', {
    token: tenantB.token,
  });
  if (tenantBAudits.items.some((item) => item.company === tenantA.company.id)) {
    throw new Error('Tenant B acessou auditoria do tenant A.');
  }

  console.log('8/8 Regras de negócio PocketBase OK');
}

main().catch((error) => {
  console.error(error.body ? JSON.stringify(error.body) : error.message);
  process.exit(1);
});
