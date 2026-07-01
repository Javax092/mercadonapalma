# Regras de backend e segurança

O backend usa PocketBase 0.22.21. As regras de acesso do schema são a barreira
de isolamento por mercado e os hooks validam invariantes de domínio que não
cabem nas expressões de acesso.

## Papéis

- `owner`: administrador do mercado. Pode configurar o mercado, gerenciar
  usuários, editar e inativar produtos e registrar movimentações.
- `manager`: pode cadastrar e editar produtos e registrar movimentações, mas
  não pode inativar produtos nem alterar configurações do mercado.
- `employee`: operador. Pode consultar produtos e registrar movimentações.
- `viewer`: acesso somente para consulta.

Os nomes foram preservados para manter compatibilidade com os usuários e o
front-end existentes.

## Regra de estoque

- Entrada soma a quantidade ao saldo.
- Saída subtrai a quantidade do saldo.
- Ajuste define o saldo final informado, nunca uma diferença.
- Ajustes que reduzam o saldo exigem justificativa.
- Saldo negativo é bloqueado por padrão. Só é aceito quando
  `companies.allow_negative_stock` estiver habilitado por um `owner`.
- Produtos inativos não recebem movimentações.

O endpoint autenticado `POST /api/mercado/stock-movements` executa leitura do
produto, validação, alteração do saldo, histórico e auditoria em uma única
transação SQLite. A criação direta em `stock_movements` está bloqueada.

## Auditoria

`audit_logs` é escrita apenas pelo servidor e pode ser lida somente pelo
`owner` do mesmo mercado. Os eventos cobrem produtos, movimentações e
configurações. Tokens, senhas e dados de autenticação não são armazenados.

## Schema e implantação

O snapshot está em `pocketbase/pb_schema.json`. A migration versionada em
`pb_migrations/1761897600_harden_inventory_backend.js` é montada pelo
`docker-compose.yml` e executada automaticamente na inicialização.

Validação de integração:

```bash
node scripts/test-business-rules.mjs
node scripts/smoke-pocketbase.mjs
```

`PB_ADMIN_EMAIL` e `PB_ADMIN_PASSWORD` são obrigatórias. `POCKETBASE_URL` é
opcional e permite executar os testes em outro ambiente controlado.
Nunca execute a suíte contra a base de produção, pois ela cria tenants de
teste.
