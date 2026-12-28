// Package orders takes click-and-collect orders for the bakery.
package orders

import (
	"fmt"
	"time"
)

// Line is one item of an order.
type Line struct {
	Item string `json:"item"`
	Qty  int    `json:"qty"`
}

// NewOrder is what a customer sends to place an order. PickupSlot is
// optional; without it the order is for collection as soon as it is ready.
type NewOrder struct {
	Customer   string `json:"customer"`
	PickupSlot string `json:"pickup_slot,omitempty"`
	Lines      []Line `json:"lines"`
}

// Status is where an order is in its life.
type Status string

const (
	StatusPlaced    Status = "placed"
	StatusCollected Status = "collected"
)

// Order is a placed order.
type Order struct {
	ID             string    `json:"id"`
	Customer       string    `json:"customer"`
	PickupSlot     string    `json:"pickup_slot,omitempty"`
	Lines          []Line    `json:"lines"`
	SubtotalCents  int       `json:"subtotal_cents"`
	PackagingCents int       `json:"packaging_cents"`
	VATCents       int       `json:"vat_cents"`
	TotalCents     int       `json:"total_cents"`
	Status         Status    `json:"status"`
	PlacedAt       time.Time `json:"placed_at"`
}

// ValidationError lists the fields of a NewOrder that are not acceptable.
type ValidationError struct {
	Fields map[string]string
}

func (e *ValidationError) Error() string {
	return fmt.Sprintf("invalid order: %d field(s)", len(e.Fields))
}
