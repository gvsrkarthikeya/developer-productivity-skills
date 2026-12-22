package orders

import (
	"fmt"
	"sync"
	"time"
)

// SlotError reports that a pickup slot cannot take more items.
type SlotError struct {
	Slot string
	Left int
}

func (e *SlotError) Error() string {
	return fmt.Sprintf("pickup slot %s has room for %d more items", e.Slot, e.Left)
}

// ValidSlot reports whether s is a quarter hour ("HH:MM") between 07:00 and
// 17:45, the times the counter hands out orders.
func ValidSlot(s string) bool {
	t, err := time.Parse("15:04", s)
	if err != nil {
		return false
	}
	return t.Minute()%15 == 0 && t.Hour() >= 7 && t.Hour() < 18
}

// SlotBook tracks how many items the kitchen has promised for each pickup
// slot of the day.
type SlotBook struct {
	mu       sync.Mutex
	capacity int
	booked   map[string]int
}

// NewSlotBook returns a book where every slot can take capacity items.
func NewSlotBook(capacity int) *SlotBook {
	return &SlotBook{capacity: capacity, booked: map[string]int{}}
}

// Reserve books items into slot, or reports how much room is left.
func (b *SlotBook) Reserve(slot string, items int) *SlotError {
	b.mu.Lock()
	defer b.mu.Unlock()
	left := b.capacity - b.booked[slot]
	if items > left {
		return &SlotError{Slot: slot, Left: left}
	}
	b.booked[slot] += items
	return nil
}

// Release gives back items booked into slot.
func (b *SlotBook) Release(slot string, items int) {
	b.mu.Lock()
	defer b.mu.Unlock()
	b.booked[slot] -= items
	if b.booked[slot] <= 0 {
		delete(b.booked, slot)
	}
}

// Left returns how many more items slot can take.
func (b *SlotBook) Left(slot string) int {
	b.mu.Lock()
	defer b.mu.Unlock()
	return b.capacity - b.booked[slot]
}
