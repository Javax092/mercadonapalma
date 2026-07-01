// Regras de integridade para os endpoints CRUD nativos do PocketBase.
// As regras de acesso do schema continuam sendo a primeira barreira; estes
// hooks validam invariantes que não podem ser expressas apenas por API rules.

onRecordBeforeCreateRequest((e) => {
  const auth = e.httpContext.get('authRecord');
  const clean = (value, max) => String(value || '')
    .replace(/[\u0000-\u001f\u007f]/g, ' ')
    .replace(/\s+/g, ' ')
    .trim()
    .slice(0, max);

  e.record.set('name', clean(e.record.get('name'), 120));
  if (!e.record.get('name')) {
    throw new BadRequestError('Informe o nome do mercado.');
  }
  if (auth) {
    e.record.set('owner', auth.id);
  }
  e.record.set('active', true);
  e.record.set('plan', e.record.get('plan') || 'free');
  e.record.set('allow_negative_stock', false);
  e.record.set('default_min_stock', Math.max(0, Number(e.record.get('default_min_stock') || 0)));
  e.record.set('demo_mode', false);
}, 'companies');

onRecordBeforeUpdateRequest((e) => {
  const admin = e.httpContext.get('admin');
  if (admin) return;

  const auth = e.httpContext.get('authRecord');
  if (!auth || auth.get('role') !== 'owner') {
    throw new ForbiddenError('Apenas o administrador pode alterar configurações.');
  }

  const persisted = $app.dao().findRecordById('companies', e.record.id);
  if (persisted.id !== auth.get('company')) {
    throw new ForbiddenError('Mercado inválido para o usuário autenticado.');
  }
  if (persisted.get('name') === 'Mercadinho São José') {
    throw new ForbiddenError('Empresa demo não pode ser alterada.');
  }

  const name = String(e.record.get('name') || '').trim();
  if (!name) throw new BadRequestError('Informe o nome do mercado.');
  if (Number(e.record.get('default_min_stock') || 0) < 0) {
    throw new BadRequestError('O estoque mínimo padrão não pode ser negativo.');
  }
  e.record.set('name', name.slice(0, 120));
  e.record.set('owner', persisted.get('owner'));
}, 'companies');

onRecordAfterUpdateRequest((e) => {
  const auth = e.httpContext.get('authRecord');
  if (!auth) return;
  const audit = require(`${__hooks}/lib/audit.js`);
  audit.write($app.dao(), {
    company: auth.get('company'),
    user: auth.id,
    action: 'settings.update',
    entityType: 'company',
    entityId: e.record.id,
    metadata: {
      name: e.record.get('name'),
      allow_negative_stock: e.record.get('allow_negative_stock'),
      default_min_stock: e.record.get('default_min_stock'),
      demo_mode: e.record.get('demo_mode'),
    },
  });
}, 'companies');

onRecordBeforeCreateRequest((e) => {
  const admin = e.httpContext.get('admin');
  if (admin) {
    e.record.set('name', String(e.record.get('name') || '').trim().slice(0, 120));
    e.record.set('role', e.record.get('role') || 'employee');
    e.record.set('active', e.record.get('active') !== false);
    return;
  }
  // Cadastro público cria sempre um usuário sem privilégios e sem tenant.
  e.record.set('name', String(e.record.get('name') || '').trim().slice(0, 120));
  e.record.set('company', '');
  e.record.set('role', 'employee');
  e.record.set('active', true);
}, 'users');

onRecordBeforeUpdateRequest((e) => {
  const admin = e.httpContext.get('admin');
  if (admin) return;

  const auth = e.httpContext.get('authRecord');
  if (!auth) throw new ForbiddenError('Autenticação obrigatória.');

  const persisted = $app.dao().findRecordById('users', e.record.id);
  const isSelf = auth.id === e.record.id;
  const oldCompany = persisted.get('company') || '';
  const newCompany = e.record.get('company') || '';
  const newRole = e.record.get('role') || '';

  const isOwnerOnboarding = isSelf && oldCompany === '' && newCompany !== '' &&
    newRole === 'owner' && e.record.get('active') === true;
  const isOwnerManagingOwnCompany = auth.get('role') === 'owner' &&
    oldCompany === auth.get('company') && newCompany === auth.get('company');

  if (!isOwnerOnboarding && !isOwnerManagingOwnCompany) {
    throw new ForbiddenError('Usuário sem permissão para alterar esse cadastro.');
  }
  if (!['owner', 'manager', 'employee', 'viewer'].includes(newRole)) {
    throw new BadRequestError('Perfil de usuário inválido.');
  }
}, 'users');

onRecordAuthRequest((e) => {
  if (e.record.get('active') !== true) {
    throw new ForbiddenError('Usuário inativo. Procure o administrador do mercado.');
  }
}, 'users');

onRecordBeforeCreateRequest((e) => {
  const auth = e.httpContext.get('authRecord');
  if (!auth) throw new ForbiddenError('Autenticação obrigatória.');
  if (!['owner', 'manager'].includes(auth.get('role'))) {
    throw new ForbiddenError('Você não tem permissão para cadastrar produtos.');
  }
  if (e.record.get('company') !== auth.get('company')) {
    throw new ForbiddenError('Mercado inválido para o usuário autenticado.');
  }

  const validation = require(`${__hooks}/lib/validation.js`);
  validation.validateProduct($app.dao(), e.record, null);
  e.record.set('active', true);
  // Todo saldo nasce de uma movimentação, inclusive o saldo inicial.
  e.record.set('current_stock', 0);
}, 'products');

onRecordBeforeUpdateRequest((e) => {
  const admin = e.httpContext.get('admin');
  const persisted = $app.dao().findRecordById('products', e.record.id);
  if (!admin) {
    const auth = e.httpContext.get('authRecord');
    if (!auth || persisted.get('company') !== auth.get('company')) {
      throw new ForbiddenError('Produto não pertence ao mercado atual.');
    }
    if (!['owner', 'manager'].includes(auth.get('role'))) {
      throw new ForbiddenError('Você não tem permissão para editar produtos.');
    }
    if (persisted.get('active') === true && e.record.get('active') !== true && auth.get('role') !== 'owner') {
      throw new ForbiddenError('Apenas o administrador pode inativar produtos.');
    }
  }

  if (Number(persisted.get('current_stock') || 0) !== Number(e.record.get('current_stock') || 0)) {
    throw new ForbiddenError('Altere o estoque registrando uma movimentação.');
  }
  if (e.record.get('company') !== persisted.get('company')) {
    throw new ForbiddenError('Não é permitido transferir produto entre mercados.');
  }
  const company = $app.dao().findRecordById('companies', persisted.get('company'));
  if (company.get('name') === 'Mercadinho São José' && e.record.get('active') !== true) {
    throw new ForbiddenError('Produtos da demo não podem ser desativados.');
  }
  const validation = require(`${__hooks}/lib/validation.js`);
  validation.validateProduct($app.dao(), e.record, e.record.id);
}, 'products');

onRecordAfterCreateRequest((e) => {
  const auth = e.httpContext.get('authRecord');
  if (!auth) return;
  const audit = require(`${__hooks}/lib/audit.js`);
  audit.write($app.dao(), {
    company: auth.get('company'),
    user: auth.id,
    action: 'product.create',
    entityType: 'product',
    entityId: e.record.id,
    metadata: {
      name: e.record.get('name'),
      barcode: e.record.get('barcode'),
      active: e.record.get('active'),
    },
  });
}, 'products');

onRecordAfterUpdateRequest((e) => {
  const auth = e.httpContext.get('authRecord');
  if (!auth) return;
  const action = e.record.get('active') === true ? 'product.update' : 'product.deactivate';
  const audit = require(`${__hooks}/lib/audit.js`);
  audit.write($app.dao(), {
    company: auth.get('company'),
    user: auth.id,
    action,
    entityType: 'product',
    entityId: e.record.id,
    metadata: {
      name: e.record.get('name'),
      barcode: e.record.get('barcode'),
      active: e.record.get('active'),
    },
  });
}, 'products');
