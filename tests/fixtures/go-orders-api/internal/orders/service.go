package orders

import (
	"errors"
	"fmt"
	"strings"
	"sync"
	"time"

	"example.com/orders/internal/pricing"
)

var (
	ErrNotFound         = errors.New("order not found")
	ErrAlreadyCollected = errors.New("order already collected")
)

// Service places, finds and hands out orders. Orders are kept in memory.
type Service struct {
	menu    *Menu
	slots   *SlotBook
	pricing pricing.Options
	now     func() time.Time

	mu     sync.Mutex
	seq    int
	orders map[string]*Order
}

// NewService returns a service with no orders.
func NewService(menu *Menu, slots *SlotBook, opts pricing.Options) *Service {
	return &Service{
		menu:    menu,
		slots:   slots,
		pricing: opts,
		now:     time.Now,
		orders:  map[string]*Order{},
	}
}

// Menu returns the menu orders are placed against.
func (s *Service) Menu() *Menu { return s.menu }

func (s *Service) validate(n NewOrder) error {
	fields := map[string]string{}
	if strings.TrimSpace(n.Customer) == "" {
		fields["customer"] = "required"
	}
	if n.PickupSlot != "" && !ValidSlot(n.PickupSlot) {
		fields["pickup_slot"] = "must be a quarter hour between 07:00 and 17:45"
	}
	switch {
	case len(n.Lines) == 0:
		fields["lines"] = "at least one line"
	case len(n.Lines) > 20:
		fields["lines"] = "at most 20 lines"
	}
	for i, l := range n.Lines {
		if _, ok := s.menu.Lookup(l.Item); !ok {
			fields[fmt.Sprintf("lines[%d].item", i)] = "not on the menu"
		}
		if l.Qty < 1 || l.Qty > 48 {
			fields[fmt.Sprintf("lines[%d].qty", i)] = "between 1 and 48"
		}
	}
	if len(fields) > 0 {
		return &ValidationError{Fields: fields}
	}
	return nil
}

// Place validates and prices an order, books its pickup slot if it has one,
// and stores it.
func (s *Service) Place(n NewOrder) (Order, error) {
	if err := s.validate(n); err != nil {
		return Order{}, err
	}
	lines := make([]pricing.Line, len(n.Lines))
	items := 0
	for i, l := range n.Lines {
		it, _ := s.menu.Lookup(l.Item)
		lines[i] = pricing.Line{UnitCents: it.PriceCents, Qty: l.Qty}
		items += l.Qty
	}
	b, err := pricing.Quote(lines, s.pricing)
	if err != nil {
		return Order{}, err
	}
	if n.PickupSlot != "" {
		err = s.slots.Reserve(n.PickupSlot, items)
	}
	if err != nil {
		return Order{}, err
	}

	s.mu.Lock()
	defer s.mu.Unlock()
	s.seq++
	o := Order{
		ID:             fmt.Sprintf("B-%04d", s.seq),
		Customer:       strings.TrimSpace(n.Customer),
		PickupSlot:     n.PickupSlot,
		Lines:          append([]Line(nil), n.Lines...),
		SubtotalCents:  b.SubtotalCents,
		PackagingCents: b.PackagingCents,
		VATCents:       b.VATCents,
		TotalCents:     b.TotalCents,
		Status:         StatusPlaced,
		PlacedAt:       s.now().UTC(),
	}
	s.orders[o.ID] = &o
	return o, nil
}

// Get returns the order with the given id.
func (s *Service) Get(id string) (Order, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	o, ok := s.orders[id]
	if !ok {
		return Order{}, ErrNotFound
	}
	return *o, nil
}

// Collect marks an order as handed to the customer.
func (s *Service) Collect(id string) (Order, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	o, ok := s.orders[id]
	if !ok {
		return Order{}, ErrNotFound
	}
	if o.Status == StatusCollected {
		return Order{}, ErrAlreadyCollected
	}
	o.Status = StatusCollected
	return *o, nil
}
