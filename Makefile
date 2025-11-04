.PHONY: help build run test clean docker-build docker-run migrate-up migrate-down fmt lint vet

# Variables
APP_NAME=order-service
DOCKER_IMAGE=hub-order-service
DOCKER_TAG=latest
GO_FILES=$(shell find . -name '*.go' -not -path "./vendor/*")

# Default target
help:
	@echo "Available targets:"
	@echo "  build         - Build the application"
	@echo "  run           - Run the application"
	@echo "  test          - Run all tests"
	@echo "  test-unit     - Run unit tests"
	@echo "  test-integration - Run integration tests"
	@echo "  test-coverage - Run tests with coverage"
	@echo "  clean         - Clean build artifacts"
	@echo "  docker-build  - Build Docker image"
	@echo "  docker-run    - Run Docker container"
	@echo "  docker-up     - Start all services with docker-compose"
	@echo "  docker-down   - Stop all services"
	@echo "  migrate-up    - Run database migrations up"
	@echo "  migrate-down  - Run database migrations down"
	@echo "  fmt           - Format code"
	@echo "  lint          - Run linter"
	@echo "  vet           - Run go vet"

# Build the application
build:
	@echo "Building $(APP_NAME)..."
	@go build -o bin/$(APP_NAME) cmd/server/main.go
	@echo "Build complete: bin/$(APP_NAME)"

# Run the application
run:
	@echo "Running $(APP_NAME)..."
	@go run cmd/server/main.go

# Run all tests
test:
	@echo "Running tests..."
	@go test -v ./...

# Run unit tests
test-unit:
	@echo "Running unit tests..."
	@go test -v -short ./...

# Run integration tests
test-integration:
	@echo "Running integration tests..."
	@go test -v -run Integration ./...

# Run tests with coverage
test-coverage:
	@echo "Running tests with coverage..."
	@go test -v -coverprofile=coverage.out ./...
	@go tool cover -html=coverage.out -o coverage.html
	@echo "Coverage report generated: coverage.html"

# Clean build artifacts
clean:
	@echo "Cleaning..."
	@rm -rf bin/
	@rm -f coverage.out coverage.html
	@echo "Clean complete"

# Build Docker image
docker-build:
	@echo "Building Docker image..."
	@docker build -t $(DOCKER_IMAGE):$(DOCKER_TAG) .
	@echo "Docker image built: $(DOCKER_IMAGE):$(DOCKER_TAG)"

# Run Docker container
docker-run:
	@echo "Running Docker container..."
	@docker run -p 50055:50055 -p 8085:8085 $(DOCKER_IMAGE):$(DOCKER_TAG)

# Start all services with docker-compose
docker-up:
	@echo "Starting services with docker-compose..."
	@docker-compose up -d
	@echo "Services started"

# Stop all services
docker-down:
	@echo "Stopping services..."
	@docker-compose down
	@echo "Services stopped"

# Run database migrations up
migrate-up:
	@echo "Running migrations up..."
	@migrate -path migrations -database "postgresql://postgres:postgres@localhost:5435/hub_order_service_db?sslmode=disable" up
	@echo "Migrations complete"

# Run database migrations down
migrate-down:
	@echo "Running migrations down..."
	@migrate -path migrations -database "postgresql://postgres:postgres@localhost:5435/hub_order_service_db?sslmode=disable" down
	@echo "Migrations rolled back"

# Format code
fmt:
	@echo "Formatting code..."
	@gofmt -w $(GO_FILES)
	@echo "Code formatted"

# Run linter
lint:
	@echo "Running linter..."
	@golangci-lint run ./...
	@echo "Linting complete"

# Run go vet
vet:
	@echo "Running go vet..."
	@go vet ./...
	@echo "Vet complete"

# Install dependencies
deps:
	@echo "Installing dependencies..."
	@go mod download
	@go mod tidy
	@echo "Dependencies installed"

# Generate mocks
mocks:
	@echo "Generating mocks..."
	@mockgen -source=internal/domain/repository/i_order_repository.go -destination=internal/domain/repository/mock_order_repository.go -package=repository
	@echo "Mocks generated"

# Run the application with hot reload (requires air)
dev:
	@echo "Starting development server with hot reload..."
	@air

# Show logs
logs:
	@docker-compose logs -f order-service

