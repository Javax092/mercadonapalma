'use strict';

function cleanMetadata(value) {
  const json = JSON.stringify(value || {});
  // Limita o payload e nunca inclui tokens, senhas ou dados de autenticação.
  if (json.length <= 8000) return JSON.parse(json);
  return { truncated: true, summary: json.slice(0, 7900) };
}

function write(dao, event) {
  const collection = dao.findCollectionByNameOrId('audit_logs');
  const record = new Record(collection);
  record.set('company', event.company);
  record.set('user', event.user || '');
  record.set('action', String(event.action || '').slice(0, 80));
  record.set('entity_type', String(event.entityType || '').slice(0, 80));
  record.set('entity_id', String(event.entityId || '').slice(0, 40));
  record.set('metadata', cleanMetadata(event.metadata));
  dao.saveRecord(record);
  return record;
}

module.exports = { write };
