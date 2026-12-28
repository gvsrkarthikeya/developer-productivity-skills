package orders

import (
	"errors"
	"testing"
	"time"

	"example.com/orders/internal/pricing"
)

func newTestService() *Service {
	s := NewService(DefaultMenu(), NewSlotBook(24), pricing.DefaultOptions())
	s.now = func() time.Time { return time.Date(2026, 3, 14, 8, 5, 0, 0, time.UTC) }
	return s
}

func TestPlacePricesAndStoresTheOrder(t *testing.T) {
	s := newTestService()
	o, err := s.Place(NewOrder{
		Customer: " Ada ",
		Lines:    []Line{{Item: "CROISSANT", Qty: 2}, {Item: "FLAT-WHITE", Qty: 1}},
	})
	if err != nil {
		t.Fatalf("Place: %v", err)
	}
	if o.ID != "B-0001" || o.Customer != "Ada" || o.Status != StatusPlaced {
		t.Fatalf("got %+v", o)
	}
	if o.SubtotalCents != 830 || o.PackagingCents != 60 || o.VATCents != 104 || o.TotalCents != 994 {
		t.Fatalf("amounts: %+v", o)
	}
	got, err := s.Get("B-0001")
	if err != nil || got.TotalCents != 994 || !got.PlacedAt.Equal(s.now()) {
		t.Fatalf("Get: %+v, %v", got, err)
	}
}

func TestPlaceRejectsInvalidOrders(t *testing.T) {
	s := newTestService()
	_, err := s.Place(NewOrder{
		PickupSlot: "18:00",
		Lines:      []Line{{Item: "BAGEL", Qty: 1}, {Item: "QUICHE", Qty: 0}},
	})
	var invalid *ValidationError
	if !errors.As(err, &invalid) {
		t.Fatalf("want a ValidationError, got %v", err)
	}
	for _, field := range []string{"customer", "pickup_slot", "lines[0].item", "lines[1].qty"} {
		if _, ok := invalid.Fields[field]; !ok {
			t.Errorf("no error for %s in %v", field, invalid.Fields)
		}
	}
	if _, err := s.Get("B-0001"); !errors.Is(err, ErrNotFound) {
		t.Fatalf("an invalid order was stored: %v", err)
	}
}

func TestCollect(t *testing.T) {
	s := newTestService()
	o, err := s.Place(NewOrder{Customer: "Lin", Lines: []Line{{Item: "SOURDOUGH", Qty: 1}}})
	if err != nil {
		t.Fatal(err)
	}
	got, err := s.Collect(o.ID)
	if err != nil || got.Status != StatusCollected {
		t.Fatalf("Collect: %+v, %v", got, err)
	}
	if _, err := s.Collect(o.ID); !errors.Is(err, ErrAlreadyCollected) {
		t.Fatalf("second Collect: %v", err)
	}
	if _, err := s.Collect("B-9999"); !errors.Is(err, ErrNotFound) {
		t.Fatalf("unknown order: %v", err)
	}
}
