package orders

import "sort"

// Item is something on the menu. Station is where it is prepared.
type Item struct {
	Code       string `json:"code"`
	Name       string `json:"name"`
	PriceCents int    `json:"price_cents"`
	Station    string `json:"station"`
}

// Menu is the fixed list of items the bakery sells.
type Menu struct {
	items map[string]Item
}

// NewMenu builds a menu from items.
func NewMenu(items ...Item) *Menu {
	m := &Menu{items: make(map[string]Item, len(items))}
	for _, it := range items {
		m.items[it.Code] = it
	}
	return m
}

// DefaultMenu returns today's menu.
func DefaultMenu() *Menu {
	return NewMenu(
		Item{Code: "CROISSANT", Name: "Butter croissant", PriceCents: 245, Station: "oven"},
		Item{Code: "CINNAMON-BUN", Name: "Cinnamon bun", PriceCents: 310, Station: "oven"},
		Item{Code: "SOURDOUGH", Name: "Sourdough loaf", PriceCents: 520, Station: "oven"},
		Item{Code: "FLAT-WHITE", Name: "Flat white", PriceCents: 340, Station: "bar"},
		Item{Code: "OAT-LATTE", Name: "Oat latte", PriceCents: 380, Station: "bar"},
		Item{Code: "QUICHE", Name: "Leek and cheddar quiche", PriceCents: 650, Station: "counter"},
	)
}

// Lookup finds an item by code.
func (m *Menu) Lookup(code string) (Item, bool) {
	it, ok := m.items[code]
	return it, ok
}

// Items returns the menu sorted by code.
func (m *Menu) Items() []Item {
	out := make([]Item, 0, len(m.items))
	for _, it := range m.items {
		out = append(out, it)
	}
	sort.Slice(out, func(i, j int) bool { return out[i].Code < out[j].Code })
	return out
}
