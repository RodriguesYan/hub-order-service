package container

import (
	"github.com/RodriguesYan/hub-order-service/internal/application/usecase"
)

// Container defines the dependency injection container interface
type Container interface {
	// Use case getters
	GetSubmitOrderUseCase() usecase.ISubmitOrderUseCase
	GetProcessOrderUseCase() usecase.IProcessOrderUseCase
	GetCancelOrderUseCase() usecase.ICancelOrderUseCase
	GetGetOrderStatusUseCase() usecase.IGetOrderStatusUseCase
}

