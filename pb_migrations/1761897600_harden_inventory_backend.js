migrate((db) => {
  const dao = new Dao(db);

  const users = dao.findCollectionByNameOrId('users');
  const role = users.schema.getFieldByName('role');
  role.options = { maxSelect: 1, values: ['owner', 'manager', 'employee', 'viewer'] };
  dao.saveCollection(users);

  const companies = dao.findCollectionByNameOrId('companies');
  companies.schema.addField(new SchemaField({
    id: 'companies_allow_negative',
    name: 'allow_negative_stock',
    type: 'bool',
    required: false,
    options: {},
  }));
  companies.schema.addField(new SchemaField({
    id: 'companies_default_min',
    name: 'default_min_stock',
    type: 'number',
    required: false,
    options: { min: 0, max: null, noDecimal: false },
  }));
  companies.schema.addField(new SchemaField({
    id: 'companies_demo_mode',
    name: 'demo_mode',
    type: 'bool',
    required: false,
    options: {},
  }));
  dao.saveCollection(companies);

  const products = dao.findCollectionByNameOrId('products');
  products.schema.getFieldByName('current_stock').options = {
    min: null,
    max: null,
    noDecimal: false,
  };
  products.indexes = (products.indexes || []).filter((index) =>
    !String(index).includes('idx_products_company_barcode'));
  products.indexes.push(
    "CREATE UNIQUE INDEX `idx_products_company_barcode` ON `products` (`company`, `barcode`) WHERE `barcode` != ''",
  );
  dao.saveCollection(products);

  const movements = dao.findCollectionByNameOrId('stock_movements');
  movements.schema.addField(new SchemaField({
    id: 'mov_previous_stock',
    name: 'previous_stock',
    type: 'number',
    required: false,
    options: { min: null, max: null, noDecimal: false },
  }));
  movements.schema.addField(new SchemaField({
    id: 'mov_resulting_stock',
    name: 'resulting_stock',
    type: 'number',
    required: false,
    options: { min: null, max: null, noDecimal: false },
  }));
  movements.createRule = null;
  movements.indexes = (movements.indexes || []).filter((index) =>
    !String(index).includes('idx_movements_'));
  movements.indexes.push(
    "CREATE INDEX `idx_movements_company_created` ON `stock_movements` (`company`, `created`)",
    "CREATE INDEX `idx_movements_product_created` ON `stock_movements` (`product`, `created`)",
  );
  dao.saveCollection(movements);

  let audit;
  try {
    audit = dao.findCollectionByNameOrId('audit_logs');
  } catch (_) {
    audit = new Collection({
      id: 'audit_logs_col',
      name: 'audit_logs',
      type: 'base',
      system: false,
      listRule: "@request.auth.id != '' && @request.auth.active = true && @request.auth.role = 'owner' && company = @request.auth.company",
      viewRule: "@request.auth.id != '' && @request.auth.active = true && @request.auth.role = 'owner' && company = @request.auth.company",
      createRule: null,
      updateRule: null,
      deleteRule: null,
      schema: [
        new SchemaField({
          id: 'audit_company',
          name: 'company',
          type: 'relation',
          required: true,
          options: {
            collectionId: 'companies_col',
            cascadeDelete: false,
            minSelect: null,
            maxSelect: 1,
          },
        }),
        new SchemaField({
          id: 'audit_user',
          name: 'user',
          type: 'relation',
          required: false,
          options: {
            collectionId: '_pb_users_auth_',
            cascadeDelete: false,
            minSelect: null,
            maxSelect: 1,
          },
        }),
        new SchemaField({
          id: 'audit_action',
          name: 'action',
          type: 'text',
          required: true,
          options: { min: 1, max: 80, pattern: '' },
        }),
        new SchemaField({
          id: 'audit_entity_type',
          name: 'entity_type',
          type: 'text',
          required: true,
          options: { min: 1, max: 80, pattern: '' },
        }),
        new SchemaField({
          id: 'audit_entity_id',
          name: 'entity_id',
          type: 'text',
          required: false,
          options: { min: null, max: 40, pattern: '' },
        }),
        new SchemaField({
          id: 'audit_metadata',
          name: 'metadata',
          type: 'json',
          required: false,
          options: { maxSize: 10000 },
        }),
      ],
      indexes: [
        "CREATE INDEX `idx_audit_company_created` ON `audit_logs` (`company`, `created`)",
        "CREATE INDEX `idx_audit_entity` ON `audit_logs` (`entity_type`, `entity_id`)",
      ],
    });
  }
  dao.saveCollection(audit);
}, (db) => {
  const dao = new Dao(db);
  const movements = dao.findCollectionByNameOrId('stock_movements');
  movements.schema.removeField('mov_previous_stock');
  movements.schema.removeField('mov_resulting_stock');
  dao.saveCollection(movements);

  const companies = dao.findCollectionByNameOrId('companies');
  companies.schema.removeField('companies_allow_negative');
  companies.schema.removeField('companies_default_min');
  companies.schema.removeField('companies_demo_mode');
  dao.saveCollection(companies);

  try {
    dao.deleteCollection(dao.findCollectionByNameOrId('audit_logs'));
  } catch (_) {
    // Migração já revertida.
  }
});
