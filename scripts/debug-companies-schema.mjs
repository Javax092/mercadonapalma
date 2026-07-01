import { readFile } from 'node:fs/promises';

const baseUrl = process.env.POCKETBASE_URL ?? 'http://127.0.0.1:8090';
const adminEmail = process.env.PB_ADMIN_EMAIL;
const adminPassword = process.env.PB_ADMIN_PASSWORD;
const ownerId = process.env.OWNER_ID;
const ownerEmail = process.env.OWNER_EMAIL;
const ownerPassword = process.env.OWNER_PASSWORD;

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
    const error = new Error(`${options.method ?? 'GET'} ${path} failed`);
    error.statusCode = response.status;
    error.body = body;
    throw error;
  }

  return body;
}

function fieldSummary(field) {
  return {
    id: field.id,
    name: field.name,
    type: field.type,
    required: field.required,
    unique: field.unique,
    options: field.options,
  };
}

function collectionSummary(collection) {
  return {
    id: collection.id,
    name: collection.name,
    type: collection.type,
    listRule: collection.listRule,
    viewRule: collection.viewRule,
    createRule: collection.createRule,
    updateRule: collection.updateRule,
    deleteRule: collection.deleteRule,
    fields: collection.schema.map(fieldSummary),
  };
}

function byName(collection, name) {
  return collection.schema.find((field) => field.name === name);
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
  const realCompanies = await request('/api/collections/companies', {
    token: adminToken,
  });
  const localSchema = JSON.parse(await readFile('pocketbase/pb_schema.json', 'utf8'));
  const localCompanies = localSchema.find((collection) => collection.name === 'companies');

  console.log('REAL COMPANIES SCHEMA');
  console.log(JSON.stringify(collectionSummary(realCompanies), null, 2));

  console.log('LOCAL PB_SCHEMA COMPANIES');
  console.log(JSON.stringify(collectionSummary(localCompanies), null, 2));

  const realNames = new Set(realCompanies.schema.map((field) => field.name));
  const localNames = new Set(localCompanies.schema.map((field) => field.name));
  console.log('SCHEMA FIELD DIFF');
  console.log(JSON.stringify({
    missingInReal: [...localNames].filter((name) => !realNames.has(name)),
    extraInReal: [...realNames].filter((name) => !localNames.has(name)),
  }, null, 2));

  console.log('REQUIRED FIELDS');
  console.log(JSON.stringify(
    realCompanies.schema.filter((field) => field.required).map(fieldSummary),
    null,
    2,
  ));

  console.log('OWNER RELATION FIELD');
  console.log(JSON.stringify(fieldSummary(byName(realCompanies, 'owner')), null, 2));

  console.log('PLAN SELECT FIELD');
  console.log(JSON.stringify(fieldSummary(byName(realCompanies, 'plan')), null, 2));

  if (ownerId) {
    try {
      const owner = await request(`/api/collections/users/records/${ownerId}`, {
        token: adminToken,
      });
      console.log('OWNER RECORD BY OWNER_ID');
      console.log(JSON.stringify({
        id: owner.id,
        email: owner.email,
        name: owner.name,
        role: owner.role,
        company: owner.company,
        active: owner.active,
      }, null, 2));
    } catch (error) {
      console.log('OWNER RECORD LOOKUP FAILED');
      console.log(JSON.stringify({
        statusCode: error.statusCode,
        message: error.body?.message,
        data: error.body?.data,
        raw: error.body,
      }, null, 2));
    }
  }

  if (ownerEmail && ownerPassword) {
    const auth = await request('/api/collections/users/auth-with-password', {
      method: 'POST',
      body: JSON.stringify({
        identity: ownerEmail,
        password: ownerPassword,
      }),
    });

    const body = {
      name: process.env.COMPANY_NAME ?? 'Mercado RL',
      phone: process.env.COMPANY_PHONE ?? '92985475419',
      owner: auth.record.id,
      active: true,
      plan: 'free',
    };

    console.log('AUTH RECORD USED BY CREATE RULE');
    console.log(JSON.stringify({
      id: auth.record.id,
      email: auth.record.email,
      role: auth.record.role,
      company: auth.record.company,
      active: auth.record.active,
    }, null, 2));

    console.log('CREATE COMPANY PAYLOAD');
    console.log(JSON.stringify(body, null, 2));

    try {
      const company = await request('/api/collections/companies/records', {
        method: 'POST',
        token: auth.token,
        body: JSON.stringify(body),
      });
      console.log('CREATE COMPANY RESPONSE');
      console.log(JSON.stringify({
        statusCode: 200,
        company,
      }, null, 2));
    } catch (error) {
      console.log('CREATE COMPANY RESPONSE');
      console.log(JSON.stringify({
        statusCode: error.statusCode,
        message: error.body?.message,
        data: error.body?.data,
        raw: error.body,
      }, null, 2));
      process.exitCode = 1;
    }
  }
}

main().catch((error) => {
  console.error(error.message);
  if (error.body) console.error(JSON.stringify(error.body, null, 2));
  process.exit(1);
});
