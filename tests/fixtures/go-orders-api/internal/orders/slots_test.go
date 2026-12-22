package orders

import "testing"

func TestReserveUntilTheSlotIsFull(t *testing.T) {
	b := NewSlotBook(6)
	if err := b.Reserve("08:30", 4); err != nil {
		t.Fatalf("first booking: %v", err)
	}
	err := b.Reserve("08:30", 3)
	if err == nil || err.Left != 2 || err.Slot != "08:30" {
		t.Fatalf("want room for 2, got %v", err)
	}
	if err := b.Reserve("08:45", 6); err != nil {
		t.Fatalf("other slot: %v", err)
	}
	b.Release("08:30", 4)
	if left := b.Left("08:30"); left != 6 {
		t.Fatalf("after release: %d left", left)
	}
}

func TestValidSlot(t *testing.T) {
	cases := map[string]bool{
		"07:00": true, "08:45": true, "17:45": true,
		"06:45": false, "18:00": false, "08:10": false, "noon": false,
	}
	for slot, want := range cases {
		if got := ValidSlot(slot); got != want {
			t.Errorf("ValidSlot(%q) = %v, want %v", slot, got, want)
		}
	}
}
