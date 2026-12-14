package main

import (
	"testing"
	"time"
)

func TestCacheEntryExpires(t *testing.T) {
	c := NewCache(10 * time.Millisecond)
	c.Set("A1", 10.0)
	if _, ok := c.Get("A1"); !ok {
		t.Fatal("expected a fresh entry")
	}
	time.Sleep(20 * time.Millisecond)
	if _, ok := c.Get("A1"); ok {
		t.Fatal("expected the entry to expire")
	}
}

func TestInvalidateRemovesEntry(t *testing.T) {
	c := NewCache(time.Minute)
	c.Set("B2", 25.0)
	c.Invalidate("B2")
	if _, ok := c.Get("B2"); ok {
		t.Fatal("expected the entry to be removed")
	}
}
