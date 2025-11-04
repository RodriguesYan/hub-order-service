# Hub Order Service

**Microservice for order management in the Hub Investments platform**

## Overview

The Hub Order Service is a Go-based microservice that handles order submission, processing, execution, and management for the Hub Investments trading platform. It implements a saga pattern for distributed transactions and ensures consistency across multiple services.

## Features

- ✅ **Order Submission**: Submit market, limit, stop-loss, and stop-limit orders
- ✅ **Order Processing**: Asynchronous order processing with RabbitMQ
- ✅ **Saga Pattern**: Distributed transaction management with automatic compensation
- ✅ **Idempotency**: Prevent duplicate order submissions
- ✅ **Real-time Market Data**: Integration with Market Data Service
- ✅ **Balance Management**: Integration with Account/Balance Service
- ✅ **Position Updates**: Event-driven position updates via RabbitMQ
- ✅ **Order History**: Query order status and history
- ✅ **Observability**: Structured logging, metrics, distributed tracing

## Architecture

```
Client → API Gateway → Order Service
                       ├─ gRPC Server (port 50055)
                       ├─ Order Processing Workers
                       ├─ Saga Coordinator
                       └─ Event Publisher (RabbitMQ)

External Dependencies:
├─ Market Data Service (gRPC)
├─ Account/Balance Service (gRPC)
├─ Position Service (RabbitMQ events)
├─ PostgreSQL (orders database)
├─ Redis (idempotency cache)
└─ RabbitMQ (async processing)
```

For detailed architecture, see [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)

## Quick Start

### Prerequisites

- Go 1.22+
- PostgreSQL 15+
- Redis 7.0+
- RabbitMQ 3.12+
- Running microservices:
  - hub-market-data-service (port 50054)
  - hub-account-service (port 50056) ⚠️ **REQUIRED**
  - hub-user-service (port 50051)

### Installation

```bash
# Clone repository
cd hub-order-service

# Install dependencies
go mod download

# Copy configuration
cp config/config.example.yaml config/config.yaml

# Edit configuration
nano config/config.yaml
```

### Configuration

Edit `config/config.yaml`:

```yaml
server:
  grpc_port: 50055
  http_port: 8085

database:
  host: localhost
  port: 5432
  database: hub_order_service_db
  user: postgres
  password: postgres

redis:
  host: localhost
  port: 6379
  db: 0

rabbitmq:
  host: localhost
  port: 5672
  user: guest
  password: guest

services:
  market_data:
    address: localhost:50054
  account:
    address: localhost:50056
```

### Database Setup

```bash
# Create database
createdb hub_order_service_db

# Run migrations
make migrate-up
```

### Run

```bash
# Development
go run cmd/server/main.go

# Production
go build -o order-service cmd/server/main.go
./order-service
```

### Docker

```bash
# Build image
docker build -t hub-order-service .

# Run container
docker-compose up -d
```

## Usage

### Submit Order (via API Gateway)

```bash
curl -X POST http://localhost:8080/api/v1/orders \
  -H "Authorization: Bearer YOUR_JWT_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "symbol": "AAPL",
    "order_type": "MARKET",
    "order_side": "BUY",
    "quantity": 10
  }'
```

**Response:**
```json
{
  "order_id": "550e8400-e29b-41d4-a716-446655440000",
  "status": "PENDING",
  "message": "Order submitted successfully",
  "submitted_at": "2025-11-04T10:30:00Z"
}
```

### Get Order Status

```bash
curl -X GET http://localhost:8080/api/v1/orders/{order_id} \
  -H "Authorization: Bearer YOUR_JWT_TOKEN"
```

### Cancel Order

```bash
curl -X PUT http://localhost:8080/api/v1/orders/{order_id}/cancel \
  -H "Authorization: Bearer YOUR_JWT_TOKEN"
```

## API Documentation

### gRPC Methods

| Method | Description | Request | Response |
|--------|-------------|---------|----------|
| `SubmitOrder` | Submit new order | `SubmitOrderRequest` | `SubmitOrderResponse` |
| `GetOrderDetails` | Get order details | `GetOrderDetailsRequest` | `GetOrderDetailsResponse` |
| `GetOrderStatus` | Get order status | `GetOrderStatusRequest` | `GetOrderStatusResponse` |
| `CancelOrder` | Cancel pending order | `CancelOrderRequest` | `CancelOrderResponse` |
| `GetOrderHistory` | Get user's order history | `GetOrderHistoryRequest` | `GetOrderHistoryResponse` |

For detailed API documentation, see [docs/API.md](docs/API.md)

## Development

### Project Structure

```
hub-order-service/
├── cmd/
│   └── server/
│       └── main.go              # Application entry point
├── internal/
│   ├── domain/                  # Domain layer (DDD)
│   │   ├── model/               # Domain models
│   │   ├── repository/          # Repository interfaces
│   │   └── service/             # Domain services
│   ├── application/             # Application layer
│   │   ├── usecase/             # Use cases
│   │   ├── command/             # Commands and DTOs
│   │   └── saga/                # Saga coordinator
│   ├── infrastructure/          # Infrastructure layer
│   │   ├── persistence/         # Database repositories
│   │   ├── messaging/           # RabbitMQ integration
│   │   └── external/            # External service clients
│   └── presentation/            # Presentation layer
│       ├── grpc/                # gRPC handlers
│       └── http/                # HTTP handlers (if needed)
├── pkg/                         # Shared packages
│   ├── logger/                  # Logging utilities
│   ├── database/                # Database utilities
│   ├── cache/                   # Cache utilities
│   └── messaging/               # Messaging utilities
├── config/                      # Configuration files
├── migrations/                  # Database migrations
├── scripts/                     # Utility scripts
├── docs/                        # Documentation
└── deployments/                 # Deployment configs
```

### Running Tests

```bash
# Run all tests
make test

# Run unit tests
make test-unit

# Run integration tests
make test-integration

# Run with coverage
make test-coverage
```

### Code Quality

```bash
# Format code
make fmt

# Run linter
make lint

# Run static analysis
make vet
```

## Saga Pattern

The Order Service implements an **orchestration-based saga pattern** to ensure consistency across distributed transactions:

### Saga Steps

1. **Validate Order** - Validate order can be processed
2. **Check Market Data** - Get real-time price and validate market conditions
3. **Reserve Balance** - Reserve funds in Account Service
4. **Mark as Processing** - Update order status to PROCESSING
5. **Execute Order** - Calculate execution price and execute
6. **Deduct Balance** - Deduct order value from balance
7. **Update Position** - Publish event to Position Service
8. **Finalize Order** - Mark saga as complete

### Compensation

If any step fails, the saga automatically triggers **compensating transactions** in reverse order:
- Release reserved balance
- Revert order status
- Credit balance back (if deducted)
- Publish failure events

For detailed saga design, see [docs/SAGA_PATTERN.md](docs/SAGA_PATTERN.md)

## Monitoring

### Metrics

- `order_submissions_total` - Total order submissions
- `order_executions_total` - Total order executions
- `order_failures_total` - Total order failures
- `saga_duration_seconds` - Saga execution duration
- `order_processing_duration_seconds` - Order processing duration

### Health Check

```bash
# Check service health
curl http://localhost:50055/health
```

### Logs

Structured JSON logging:
```json
{
  "level": "info",
  "timestamp": "2025-11-04T10:30:00Z",
  "message": "Order submitted successfully",
  "order_id": "550e8400-e29b-41d4-a716-446655440000",
  "user_id": "user_123",
  "symbol": "AAPL"
}
```

## Deployment

### Docker Compose (Development)

```bash
# Start all services
docker-compose up -d

# View logs
docker-compose logs -f order-service

# Stop services
docker-compose down
```

### Kubernetes (Production)

```bash
# Apply manifests
kubectl apply -f deployments/k8s/

# Check status
kubectl get pods -l app=hub-order-service

# View logs
kubectl logs -l app=hub-order-service -f
```

## Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## License

This project is part of the Hub Investments platform.

## Related Services

- [hub-api-gateway](https://github.com/RodriguesYan/hub-api-gateway) - API Gateway
- [hub-user-service](https://github.com/RodriguesYan/hub-user-service) - User Service
- [hub-market-data-service](https://github.com/RodriguesYan/hub-market-data-service) - Market Data Service
- [hub-proto-contracts](https://github.com/RodriguesYan/hub-proto-contracts) - Proto Contracts

## Support

For issues and questions, please open an issue on GitHub.

---

**Status:** 🚧 In Development  
**Version:** 0.1.0  
**Last Updated:** November 4, 2025

