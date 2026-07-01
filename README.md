# Mercado na Palma da Mão

As regras de isolamento, permissões, estoque transacional, auditoria e
implantação estão documentadas em [BACKEND_SECURITY.md](BACKEND_SECURITY.md).

SaaS multi-tenant, mobile-first, para pequenos mercadinhos controlarem produtos e estoque pelo celular.

A versão 2.0 oferece onboarding guiado, dashboard gerencial, alertas de reposição, histórico de entradas e saídas e um ambiente de demonstração comercial. O isolamento entre empresas e o cálculo de estoque são validados no PocketBase.

## Principais recursos

- cadastro e autenticação de usuários;
- onboarding obrigatório para criação do mercadinho;
- isolamento de dados por empresa;
- cadastro, busca e filtros de produtos;
- status de estoque: `OK`, `Baixo estoque` e `Sem estoque`;
- entradas, saídas e ajustes com histórico auditável;
- bloqueio de saída maior que o saldo disponível;
- dashboard com métricas, valor estimado e alertas de reposição;
- ambiente de demonstração protegido;
- interface responsiva para Flutter Web e dispositivos móveis.

## Arquitetura e tecnologias

| Camada | Tecnologia | Responsabilidade |
| --- | --- | --- |
| Aplicação | Flutter 3.22 | Interface web e mobile-first |
| Estado | Riverpod | Estado, dependências e carregamento assíncrono |
| Navegação | GoRouter | Rotas públicas, privadas e onboarding obrigatório |
| Backend | PocketBase 0.22.21 | Autenticação, dados, regras e hooks de estoque |
| Automações | n8n 1.94.1 | Integrações e automações futuras |
| Infraestrutura | Docker Compose | Execução e persistência dos serviços locais |

Timezone padrão: `America/Manaus`.

## Pré-requisitos

- Docker com Docker Compose;
- Flutter `3.22.x`;
- Dart `3.4.x`;
- Node.js 18 ou superior para seed e smoke tests.

Confirme o ambiente antes de iniciar:

```bash
docker compose version
flutter --version
node --version
```

## Primeira configuração

### 1. Iniciar os serviços

Na raiz do projeto, execute:

```bash
docker compose up -d
docker compose ps
```

Serviços locais:

| Serviço | Endereço | Persistência |
| --- | --- | --- |
| PocketBase | http://localhost:8090 | `./pb_data` |
| Administração do PocketBase | http://localhost:8090/_/ | `./pb_data` |
| n8n deste projeto | http://localhost:5679 | `./n8n_data` |

O n8n mantém a porta interna `5678`, mas é publicado em `5679` para não conflitar com outra instância que já utilize `5678` no computador.

> Não exclua `pb_data` ou `n8n_data`. Essas pastas armazenam os dados persistentes do ambiente local.

### 2. Configurar o PocketBase

1. Acesse http://localhost:8090/_/.
2. Na primeira execução, crie o administrador do PocketBase.
3. Abra `Settings > Import collections`.
4. Importe [`pocketbase/pb_schema.json`](pocketbase/pb_schema.json).
5. Em uma base já utilizada, preserve collections e registros existentes durante a importação.
6. Reinicie somente o PocketBase para carregar os hooks:

```bash
docker compose restart pocketbase
```

Verifique a saúde da API:

```bash
curl http://localhost:8090/api/health
```

### 3. Preparar a demonstração comercial

O seed cria ou atualiza a empresa de demonstração e popula seus produtos e movimentações. Informe as credenciais administrativas criadas na etapa anterior:

```bash
PB_ADMIN_EMAIL=seu-admin@exemplo.com \
PB_ADMIN_PASSWORD='sua-senha-segura' \
node scripts/seed-demo.mjs
```

Credenciais da demo local:

- empresa: `Mercadinho São José`;
- usuário: `demo@mercadonapalma.com`;
- senha: `demo123`.

Essas credenciais são destinadas somente ao ambiente local ou de apresentação. Não reutilize a senha da demo em produção.

### 4. Instalar e executar o Flutter

```bash
flutter pub get
flutter run -d chrome \
  --dart-define=POCKETBASE_URL=http://localhost:8090
```

O endereço do backend é definido em build time por `POCKETBASE_URL`. Para outro ambiente, substitua a URL no `--dart-define`.

## Uso diário no desenvolvimento

Depois da primeira configuração, o fluxo normal é:

```bash
docker compose up -d
flutter run -d chrome \
  --dart-define=POCKETBASE_URL=http://localhost:8090
```

Comandos úteis:

```bash
# Consultar containers e portas
docker compose ps

# Acompanhar os logs do backend
docker compose logs -f pocketbase

# Acompanhar os logs das automações
docker compose logs -f n8n

# Parar os containers sem apagar dados
docker compose down
```

Não use `docker compose down -v`, pois o projeto depende dos dados persistidos localmente.

## Build web

Para gerar a versão web otimizada:

```bash
flutter build web \
  --dart-define=POCKETBASE_URL=http://localhost:8090
```

Os artefatos são gerados em `build/web`.

Para homologação ou produção, use a URL HTTPS pública do PocketBase no lugar de `localhost`.

## Fluxos da aplicação

### Nova empresa

1. Na tela de login, selecione `Cadastrar empresa`.
2. Informe os dados do mercadinho e do primeiro usuário.
3. O usuário é criado com o papel `owner` e vinculado à empresa.
4. Após a conclusão, o app abre o dashboard.
5. Cadastre o primeiro produto e registre uma entrada para informar seu saldo inicial.

Se um usuário autenticado não possuir empresa, o GoRouter mantém o redirecionamento obrigatório para `/onboarding` até a vinculação ser concluída.

### Controle de estoque

Produtos são criados com estoque zero. O campo `current_stock` não deve ser editado diretamente.

- `entrada`: soma a quantidade ao saldo atual;
- `saída`: subtrai a quantidade e rejeita saldo negativo;
- `ajuste`: define o novo saldo, inclusive zero;
- toda alteração válida gera um registro em `stock_movements`.

A interface antecipa validações para orientar o usuário, mas a autoridade final é o hook [`pb_hooks/stock_movements.pb.js`](pb_hooks/stock_movements.pb.js). O hook [`pb_hooks/defaults.pb.js`](pb_hooks/defaults.pb.js) também impede alterações diretas de estoque e aplica as proteções da demo.

### Ambiente de demonstração

Na tela de login, selecione `Entrar em modo demonstração`. O dashboard exibirá o banner:

> Ambiente de Demonstração — Mercadinho São José

Proteções aplicadas:

- produtos da demo não podem ser desativados;
- a empresa demo não pode ser alterada por usuário autenticado;
- movimentações não podem ser apagadas pelas regras da collection;
- estoque continua sendo alterado exclusivamente por movimentações.

## Multi-tenancy e permissões

O campo `company` é a chave de isolamento entre tenants. As regras do PocketBase restringem consultas e alterações à empresa presente na sessão autenticada.

| Papel | Permissões principais |
| --- | --- |
| `owner` | Gerenciar empresa, usuários, produtos e estoque |
| `manager` | Gerenciar produtos e estoque |
| `employee` | Visualizar produtos e registrar movimentações |

Regras essenciais:

- `products`: acesso somente quando `company = @request.auth.company`;
- `stock_movements`: empresa e produto devem pertencer ao tenant autenticado;
- `companies`: o usuário acessa apenas sua própria empresa;
- `users`: o usuário acessa a si próprio e, conforme o papel, usuários da empresa.

Não altere essas regras sem executar novamente o smoke test de isolamento.

## Validação de qualidade

Execute antes de publicar ou apresentar:

```bash
flutter pub get
flutter test
flutter analyze
flutter build web \
  --dart-define=POCKETBASE_URL=http://localhost:8090
docker compose config
```

### Smoke test do PocketBase

Com PocketBase ativo, schema importado e hooks carregados:

```bash
PB_ADMIN_EMAIL=seu-admin@exemplo.com \
PB_ADMIN_PASSWORD='sua-senha-segura' \
node scripts/smoke-pocketbase.mjs
```

O smoke test valida:

- criação e vínculo de duas empresas independentes;
- isolamento de produtos entre tenants;
- produto iniciado com estoque zero;
- entrada e saída de estoque;
- bloqueio de saída maior que o saldo;
- bloqueio de alteração direta de `current_stock`;
- gravação do histórico de movimentações.

O teste cria registros próprios para validar o isolamento. Use um ambiente local ou de homologação, nunca a base de produção.

## Checklist antes de apresentar para cliente

- [ ] Executar `docker compose up -d`.
- [ ] Confirmar os containers com `docker compose ps`.
- [ ] Verificar http://localhost:8090/api/health.
- [ ] Confirmar que o schema está importado.
- [ ] Reiniciar o PocketBase após alterações nos hooks.
- [ ] Executar o seed da demo com credenciais administrativas.
- [ ] Executar `flutter pub get`.
- [ ] Executar `flutter test` e `flutter analyze`.
- [ ] Gerar o build web com `POCKETBASE_URL`.
- [ ] Testar o login da demo e conferir o banner correto.
- [ ] Cadastrar um produto e confirmar estoque inicial zero.
- [ ] Registrar uma entrada.
- [ ] Registrar uma saída válida.
- [ ] Testar o bloqueio de saída maior que o estoque.
- [ ] Conferir os alertas de estoque baixo no dashboard.
- [ ] Testar o isolamento multi-tenant.
- [ ] Confirmar que `pb_data` e `n8n_data` permanecem intactos.

## Estrutura do projeto

```text
lib/
├── app/                         # tema e rotas
├── core/                        # rede, constantes, erros e utilitários
├── features/
│   ├── auth/                    # login, cadastro e onboarding
│   ├── companies/               # acesso à empresa atual
│   ├── dashboard/               # indicadores e alertas
│   ├── products/                # catálogo e formulário
│   ├── reports/                 # relatórios
│   ├── settings/                # empresa e usuários
│   └── stock_movements/         # movimentações e serviço de estoque
├── shared/                      # modelos, providers e widgets reutilizáveis
└── main.dart

pb_hooks/                        # regras de negócio executadas no PocketBase
pocketbase/pb_schema.json        # schema versionado das collections
scripts/                         # seed, diagnóstico e smoke tests
docker-compose.yml               # PocketBase e n8n
```

## n8n

A instância do projeto está disponível em http://localhost:5679 e persiste dados em `./n8n_data`.

Automações previstas:

1. alertas de estoque baixo;
2. relatório diário por WhatsApp;
3. exportação para Google Sheets;
4. notificação quando um produto atingir o estoque mínimo.

Integrações multi-tenant devem manter credenciais e filtros separados por empresa. Agendamentos devem utilizar `America/Manaus`.

## Solução de problemas

### PocketBase não abre em `8090`

```bash
docker compose ps
docker compose logs pocketbase
```

Verifique se outra aplicação já utiliza a porta e se o container está saudável.

### n8n não abre

Use http://localhost:5679. A porta `5678` pode estar ocupada por outra instância e não é a porta externa deste projeto.

### Alterações nos hooks não foram aplicadas

```bash
docker compose restart pocketbase
docker compose logs pocketbase
```

### Smoke test retorna erro administrativo

Confirme `PB_ADMIN_EMAIL` e `PB_ADMIN_PASSWORD`. O script não contorna a autenticação de uma base que já possui administrador.

### Flutter não conecta ao backend

Confirme a saúde do PocketBase e execute o app com:

```bash
flutter run -d chrome \
  --dart-define=POCKETBASE_URL=http://localhost:8090
```

Em outro dispositivo ou ambiente, `localhost` precisa ser substituído por um endereço acessível pelo cliente.

## Cuidados operacionais

- faça backup de `pb_data` antes de alterações estruturais;
- não versionar senhas ou credenciais administrativas;
- não remover volumes durante atualizações de containers;
- não alterar `current_stock` fora de `stock_movements`;
- valide isolamento multi-tenant após mudanças nas regras;
- use HTTPS e credenciais próprias fora do ambiente local.
