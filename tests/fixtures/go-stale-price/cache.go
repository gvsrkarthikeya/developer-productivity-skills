package main

import (
	"sync"
	"time"
)

type entry struct {
	price   float64
	expires time.Time
}

type Cache struct {
	mu    sync.Mutex
	ttl   time.Duration
	items map[string]entry
}

func NewCache(ttl time.Duration) *Cache {
	return &Cache{ttl: ttl, items: make(map[string]entry)}
}

var cache = NewCache(5 * time.Second)

func (c *Cache) Get(sku string) (float64, bool) {
	c.mu.Lock()
	defer c.mu.Unlock()
	e, ok := c.items[sku]
	if !ok || time.Now().After(e.expires) {
		delete(c.items, sku)
		return 0, false
	}
	return e.price, true
}

func (c *Cache) Set(sku string, price float64) {
	c.mu.Lock()
	defer c.mu.Unlock()
	c.items[sku] = entry{price: price, expires: time.Now().Add(c.ttl)}
}

func (c *Cache) Invalidate(sku string) {
	c.mu.Lock()
	defer c.mu.Unlock()
	delete(c.items, sku)
}
