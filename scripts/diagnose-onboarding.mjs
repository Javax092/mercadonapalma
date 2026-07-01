import { readFile } from 'node:fs/promises';

const baseUrl = process.env.POCKETBASE_URL ?? 'http://127.0.0.1:8090';
const adminEmail = process.env.PB_ADMIN_EMAIL;
const adminPassword = process.env.PB_ADMIN_PASSWORD;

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
    const error = new Error(`${options.method ?? 'GET'} ${path} ${response.status}`);
    error.status = response.status;
    error.body = body;
    throw error;
  }

  return body;
}

function byName(collection, name) {
  return collection.schema.find((field) => field.name === name);
}

function compactCollection(collection) {
  return {
    id: collection.id,
    name: collection.name,
    listRule: collection.listRule,
    viewRule: collection.viewRule,
    createRule: collection.createRule,
    updateRule: collection.updateRule,
    deleteRule: collection.deleteRule,
    fields: collection.schema.map((field) => ({
      name: field.name,
      type: field.type,
      required: field.required,
      options: field.options,
    })),
  };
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

async function main() {
  const adminToken = await adminAuth();
  const localSchema = JSON.parse(await readFile('pocketbase/pb_schema.json', 'utf8'));
  const localCompanies = localSchema.find((collection) => collection.name === 'companies');
  const realCompanies = await request('/api/collections/companies', {
    token: adminToken,
  });

  console.log('REAL COMPANIES COLLECTION');
  console.log(JSON.stringify(compactCollection(realCompanies), null, 2));

  console.log('LOCAL PB_SCHEMA COMPANIES COLLECTION');
  console.log(JSON.stringify(compactCollection(localCompanies), null, 2));

  const realFieldNames = new Set(realCompanies.schema.map((field) => field.name));
  const localFieldNames = new Set(localCompanies.schema.map((field) => field.name));
  const missingInReal = [...localFieldNames].filter((name) => !realFieldNames.has(name));
  const extraInReal = [...realFieldNames].filter((name) => !localFieldNames.has(name));

  console.log('SCHEMA DIFF');
  console.log(JSON.stringify({ missingInReal, extraInReal }, null, 2));

  console.log('REQUIRED REAL FIELDS');
  console.log(JSON.stringify(
    realCompanies.schema
      .filter((field) => field.required)
      .map((field) => ({
        name: field.name,
        type: field.type,
        options: field.options,
      })),
    null,
    2,
  ));

  console.log('PLAN FIELD');
  console.log(JSON.stringify(byName(realCompanies, 'plan'), null, 2));

  console.log('OWNER FIELD');
  console.log(JSON.stringify(byName(realCompanies, 'owner'), null, 2));

  const stamp = Date.now();
  const email = `diagnose-${stamp}@mercadonapalma.local`;
  const password = 'demo123';
  const user = await request('/api/collections/users/records', {
    method: 'POST',
    token: adminToken,
    body: JSON.stringify({
      email,
      password,
      passwordConfirm: password,
      name: 'Diagnóstico Onboarding',
      role: 'owner',
      active: true,
    }),
  });
  const auth = await request('/api/collections/users/auth-with-password', {
    method: 'POST',
    body: JSON.stringify({ identity: email, password }),
  });

  const flutterBody = {
    name: `Mercadinho Diagnóstico ${stamp}`,
    phone: '92999990000',
    owner: user.id,
    active: true,
    plan: 'free',
  };

  console.log('CREATE COMPANY PAYLOAD');
  console.log(JSON.stringify(flutterBody, null, 2));
  console.log('AUTH RECORD USED BY RULES');
  console.log(JSON.stringify({
    id: auth.record.id,
    email: auth.record.email,
    role: auth.record.role,
    company: auth.record.company ?? null,
    active: auth.record.active,
  }, null, 2));

  try {
    const company = await request('/api/collections/companies/records', {
      method: 'POST',
      token: auth.token,
      body: JSON.stringify(flutterBody),
    });

    console.log('CREATE COMPANY RESPONSE');
    console.log(JSON.stringify({ statusCode: 200, company }, null, 2));
  } catch (error) {
    console.log('CREATE COMPANY RESPONSE');
    console.log(JSON.stringify({
      statusCode: error.status,
      message: error.body?.message,
      data: error.body?.data,
      raw: error.body,
    }, null, 2));
    process.exitCode = 1;
  }
}

main().catch((error) => {
  console.error(error.message);
  if (error.body) console.error(JSON.stringify(error.body, null, 2));
  process.exit(1);
});
