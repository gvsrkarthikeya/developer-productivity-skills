package main

// prices is the working copy used by the read path.
var prices = snapshot()

func snapshot() map[string]float64 {
	mu.RLock()
	defer mu.RUnlock()
	out := make(map[string]float64, len(store))
	for sku, price := range store {
		out[sku] = price
	}
	return out
}

func Price(sku string) (float64, bool) {
	price, ok := prices[sku]
	return price, ok
}
