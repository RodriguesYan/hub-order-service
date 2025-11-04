# =============================================================================
# Stage 1: Builder
# =============================================================================
FROM golang:1.23-alpine AS builder

# Install build dependencies
RUN apk add --no-cache git ca-certificates tzdata

# Set working directory
WORKDIR /build

# Copy go mod files
COPY go.mod go.sum ./

# Download dependencies
RUN go mod download

# Copy source code
COPY . .

# Build the application
RUN CGO_ENABLED=0 GOOS=linux go build \
    -ldflags="-w -s" \
    -o order-service \
    cmd/server/main.go

# Verify the binary
RUN test -f order-service || (echo "Binary not found!" && exit 1)

# =============================================================================
# Stage 2: Runtime
# =============================================================================
FROM alpine:3.19

# Install runtime dependencies
RUN apk add --no-cache ca-certificates tzdata

# Create non-root user
RUN addgroup -g 1000 orderservice && \
    adduser -D -u 1000 -G orderservice orderservice

# Set working directory
WORKDIR /app

# Copy binary from builder
COPY --from=builder /build/order-service .

# Copy configuration files
COPY --chown=orderservice:orderservice config/ ./config/

# Create necessary directories
RUN mkdir -p /app/logs && \
    chown -R orderservice:orderservice /app

# Switch to non-root user
USER orderservice

# Expose ports
EXPOSE 50055 8085

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=5s --retries=3 \
    CMD nc -z localhost 50055 || exit 1

# Set labels
LABEL maintainer="RodriguesYan" \
      service="hub-order-service" \
      version="0.1.0"

# Run the application
ENTRYPOINT ["/app/order-service"]

