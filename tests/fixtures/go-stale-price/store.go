package main

import "sync"

var (
	mu    sync.RWMutex
	store = map[string]float64{"A1": 10.0, "B2": 25.0}
)

func UpdatePrice(sku string, price float64) {
	mu.Lock()
	store[sku] = price
	mu.Unlock()
	cache.Invalidate(sku)
}
