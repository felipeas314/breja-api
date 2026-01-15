# Breja API

API serverless event-driven para delivery de bebidas, inspirada no Zé Delivery e iFood.

## Objetivo

Projeto de estudo para praticar:
- **AWS Lambda** e arquitetura serverless
- **Event-driven architecture** com EventBridge
- **Serverless Framework** para deploy de Lambdas
- **Terraform** para Infrastructure as Code
- Diversos serviços AWS integrados

## Stack e Divisão de Responsabilidades

```
┌─────────────────────────────────────────────────────────────┐
│                    SERVERLESS FRAMEWORK                     │
│                                                             │
│  • API Gateway (HTTP API)                                   │
│  • Lambda Functions                                         │
│  • Rotas e integrações                                      │
│  • Deploy rápido de código                                  │
│  • Emulação local (serverless offline)                     │
└─────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────┐
│                       TERRAFORM                             │
│                                                             │
│  • EventBridge (Event Bus)                                  │
│  • DynamoDB (tabelas)                                       │
│  • Cognito (autenticação)                                   │
│  • S3 (armazenamento)                                       │
│  • SNS / SES (notificações)                                │
│  • Recursos de infraestrutura                              │
└─────────────────────────────────────────────────────────────┘
```

## Arquitetura

### Visão Geral

```
                                    ┌─────────────┐
                                    │   Cognito   │
                                    │    (Auth)   │
                                    └──────┬──────┘
                                           │
┌──────────────────────────────────────────┼──────────────────────────────────────────┐
│                                   API Gateway                                        │
│                                                                                      │
│   /stores    /products    /orders    /webhooks                                      │
└──────┬───────────┬───────────┬───────────┬──────────────────────────────────────────┘
       │           │           │           │
       ▼           ▼           ▼           ▼
  ┌─────────┐ ┌─────────┐ ┌─────────┐ ┌─────────┐
  │ Stores  │ │Products │ │ Orders  │ │Webhooks │
  │ Lambda  │ │ Lambda  │ │ Lambda  │ │ Lambda  │
  └────┬────┘ └────┬────┘ └────┬────┘ └────┬────┘
       │           │           │           │
       └───────────┴─────┬─────┴───────────┘
                         │
                         ▼
              ┌─────────────────────┐
              │     EventBridge     │◄─────────────────────────────────┐
              │    (Central Bus)    │                                  │
              └──────────┬──────────┘                                  │
                         │                                             │
     ┌───────────────────┼───────────────────┐                        │
     ▼                   ▼                   ▼                        │
┌─────────┐        ┌───────────┐       ┌───────────┐                  │
│Inventory│        │Notification│      │ Analytics │                  │
│ Lambda  │───────▶│  Lambda   │       │  Lambda   │                  │
└────┬────┘        └─────┬─────┘       └─────┬─────┘                  │
     │                   │                   │                        │
     │                   ▼                   ▼                        │
     │             ┌───────────┐       ┌───────────┐                  │
     │             │ SNS / SES │       │  DynamoDB │                  │
     │             │           │       │ Analytics │                  │
     │             └───────────┘       └───────────┘                  │
     │                                                                │
     └────────────────────────────────────────────────────────────────┘
                    (publica inventory.reserved/failed)


┌─────────────────────────────────────────────────────────────────────┐
│                         DynamoDB Tables                             │
│                                                                     │
│   ┌─────────┐    ┌──────────┐    ┌─────────┐    ┌───────────┐      │
│   │ Stores  │    │ Products │    │ Orders  │    │ Inventory │      │
│   └─────────┘    └──────────┘    └─────────┘    └───────────┘      │
└─────────────────────────────────────────────────────────────────────┘
```

### Fluxo de Eventos - Novo Pedido

```
┌──────────┐     ┌───────────┐     ┌─────────┐
│ Cliente  │────▶│API Gateway│────▶│ Lambda  │
│POST /orders│   │           │     │ Orders  │
└──────────┘     └───────────┘     └────┬────┘
                                        │
                                        ▼
                              ┌───────────────────┐
                              │   EventBridge     │
                              │                   │
                              │ Event: order.created
                              └─────────┬─────────┘
                                        │
        ┌───────────────────────────────┼───────────────────────────────┐
        ▼                               ▼                               ▼
┌───────────────┐               ┌───────────────┐               ┌───────────────┐
│   Inventory   │               │  Notification │               │   Analytics   │
│   Lambda      │               │    Lambda     │               │    Lambda     │
│               │               │               │               │               │
│ Reserva stock │               │ Notifica loja │               │ Salva métricas│
│               │               │ via SNS/SES   │               │               │
└───────┬───────┘               └───────────────┘               └───────────────┘
        │
        ▼
┌───────────────────┐
│   EventBridge     │
│                   │
│ Event: inventory.reserved
│    ou inventory.failed
└─────────┬─────────┘
          │
          ▼
   ┌───────────────┐
   │    Order      │
   │    Lambda     │
   │               │
   │Atualiza status│
   └───────────────┘
```

### Catálogo de Eventos

| Evento | Produtor | Consumidores |
|--------|----------|--------------|
| `order.created` | Order Service | Inventory, Notification, Analytics |
| `order.confirmed` | Order Service | Notification (cliente) |
| `order.cancelled` | Order Service | Inventory (libera estoque), Notification |
| `inventory.reserved` | Inventory Service | Order Service |
| `inventory.failed` | Inventory Service | Order Service, Notification |
| `store.created` | Store Service | Analytics |
| `store.updated` | Store Service | Cache invalidation |
| `product.created` | Product Service | Analytics |
| `product.updated` | Product Service | Cache invalidation |

### Estrutura do Evento (padrão CloudEvents)

```json
{
  "version": "1.0",
  "id": "evt_abc123",
  "source": "breja-api.orders",
  "type": "order.created",
  "time": "2026-01-15T10:30:00Z",
  "data": {
    "orderId": "ord_123",
    "storeId": "store_456",
    "customerId": "cust_789",
    "items": [
      {
        "productId": "prod_001",
        "quantity": 2,
        "unitPrice": 15.90
      }
    ],
    "total": 31.80
  }
}
```

### Estados do Pedido

```
PENDING ──▶ CONFIRMED ──▶ PREPARING ──▶ READY ──▶ DELIVERED
    │            │             │           │
    ▼            ▼             ▼           ▼
CANCELLED   CANCELLED     CANCELLED   CANCELLED
```

Cada transição de estado gera um evento que notifica o cliente.

## Stack Tecnológica

| Camada | Serviço | Gerenciado por |
|--------|---------|----------------|
| **API** | API Gateway (HTTP API) | Serverless Framework |
| **Compute** | Lambda (Node.js) | Serverless Framework |
| **Database** | DynamoDB | Terraform |
| **Events** | EventBridge | Terraform |
| **Auth** | Cognito | Terraform |
| **Notifications** | SNS / SES | Terraform |
| **Storage** | S3 | Terraform |

## Estrutura do Projeto

```
breja-api/
├── README.md
├── package.json
├── serverless.yml              # Configuração do Serverless Framework
│
├── terraform/
│   ├── main.tf                 # Recursos de infraestrutura
│   ├── variables.tf
│   ├── outputs.tf
│   ├── backend.tf
│   │
│   ├── modules/
│   │   ├── dynamodb/
│   │   ├── eventbridge/
│   │   ├── cognito/
│   │   ├── sns/
│   │   └── s3/
│   │
│   ├── bootstrap/              # Setup inicial do state remoto
│   │
│   └── environments/
│       ├── dev.tfvars
│       └── prod.tfvars
│
├── src/
│   ├── functions/
│   │   ├── health/
│   │   ├── stores/
│   │   ├── products/
│   │   ├── orders/
│   │   ├── inventory/
│   │   ├── notifications/
│   │   └── analytics/
│   │
│   └── shared/
│       ├── events/
│       ├── database/
│       └── utils/
│
└── tests/
    ├── unit/
    └── integration/
```

## Roadmap

### Fase 1: Fundação ✅
- [x] Setup inicial do projeto Node.js
- [x] Configurar Terraform (backend S3 + DynamoDB lock)
- [x] Configurar Serverless Framework
- [x] Deploy da primeira Lambda (health check)
- [x] Configurar EventBridge (event bus)

### Fase 2: Domínio de Lojas ✅
- [x] Criar tabela DynamoDB para Stores
- [x] Implementar Lambda de Stores (CRUD)
- [x] Endpoints: POST/GET/PUT/DELETE /stores
- [x] Publicar eventos: store.created, store.updated
- [x] Busca por geolocalização (GSI)

### Fase 3: Domínio de Produtos
- [ ] Criar tabela DynamoDB para Products
- [ ] Implementar Lambda de Products (CRUD)
- [ ] Endpoints: POST/GET/PUT/DELETE /stores/{storeId}/products
- [ ] Publicar eventos: product.created, product.updated
- [ ] Configurar S3 para imagens de produtos

### Fase 4: Autenticação
- [ ] Configurar Cognito User Pool
- [ ] Implementar fluxo de signup/signin
- [ ] Integrar Cognito com API Gateway (authorizer)
- [ ] Diferenciar roles: customer, store_owner, admin

### Fase 5: Domínio de Pedidos
- [ ] Criar tabela DynamoDB para Orders
- [ ] Implementar Lambda de Orders
- [ ] Endpoint: POST /orders (criar pedido)
- [ ] Endpoint: GET /orders/{orderId} (consultar pedido)
- [ ] Endpoint: PATCH /orders/{orderId}/status (atualizar status)
- [ ] Publicar evento: order.created

### Fase 6: Inventário (Event-Driven)
- [ ] Criar tabela DynamoDB para Inventory
- [ ] Implementar Lambda de Inventory (consumer)
- [ ] Consumir evento: order.created
- [ ] Lógica de reserva de estoque
- [ ] Publicar eventos: inventory.reserved, inventory.failed
- [ ] Implementar compensação (rollback) em caso de falha

### Fase 7: Notificações
- [ ] Configurar SNS para notificações
- [ ] Configurar SES para emails
- [ ] Implementar Lambda de Notifications (consumer)
- [ ] Consumir eventos: order.created, order.confirmed, inventory.failed
- [ ] Notificar loja sobre novo pedido
- [ ] Notificar cliente sobre status do pedido

### Fase 8: Analytics (Event-Driven)
- [ ] Criar tabela DynamoDB para Analytics
- [ ] Implementar Lambda de Analytics (consumer)
- [ ] Consumir todos os eventos relevantes
- [ ] Agregar métricas: pedidos por loja, produtos mais vendidos, etc.

### Fase 9: Melhorias e Observabilidade
- [ ] Configurar CloudWatch Logs e Metrics
- [ ] Implementar X-Ray para tracing distribuído
- [ ] Criar dashboards de monitoramento
- [ ] Implementar Dead Letter Queues (DLQ)
- [ ] Adicionar retry policies nos consumers

### Fase 10: Extras (Opcional)
- [ ] Implementar cache com ElastiCache ou DynamoDB DAX
- [ ] Adicionar rate limiting no API Gateway
- [ ] Implementar webhooks para integrações externas
- [ ] CI/CD com GitHub Actions

## Pré-requisitos

- Node.js 20+
- Terraform 1.5+
- Serverless Framework 3+
- AWS CLI configurado
- Conta AWS com permissões adequadas

## Como Executar

```bash
# Instalar dependências
npm install

# 1. Setup do backend do Terraform (apenas primeira vez)
cd terraform/bootstrap
terraform init
terraform apply

# 2. Deploy da infraestrutura (EventBridge, DynamoDB, etc)
cd ..
terraform init
terraform apply -var-file=environments/dev.tfvars

# 3. Deploy das Lambdas
cd ..
npm run deploy:dev

# Ou para produção
npm run deploy:prod
```

## Scripts Disponíveis

| Script | Descrição |
|--------|-----------|
| `npm run dev` | Roda localmente com serverless-offline |
| `npm run deploy:dev` | Deploy das Lambdas para dev |
| `npm run deploy:prod` | Deploy das Lambdas para prod |
| `npm run remove` | Remove stack do Serverless |
| `npm run logs -- -f <function>` | Ver logs de uma função |
| `npm run tf:plan` | Terraform plan |
| `npm run tf:apply` | Terraform apply |
| `npm run tf:destroy` | Terraform destroy |
| `npm test` | Roda testes |

## Licença

MIT
