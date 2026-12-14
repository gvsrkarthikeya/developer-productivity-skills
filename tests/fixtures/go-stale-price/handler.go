package main

import (
	"encoding/json"
	"net/http"
	"strconv"
)

func GetPrice(sku string) (float64, bool) {
	if price, ok := cache.Get(sku); ok {
		return price, true
	}
	price, ok := Price(sku)
	if ok {
		cache.Set(sku, price)
	}
	return price, ok
}

func priceHandler(w http.ResponseWriter, r *http.Request) {
	sku := r.URL.Query().Get("sku")
	switch r.Method {
	case http.MethodGet:
		price, ok := GetPrice(sku)
		if !ok {
			http.NotFound(w, r)
			return
		}
		json.NewEncoder(w).Encode(map[string]float64{"price": price})
	case http.MethodPost:
		price, err := strconv.ParseFloat(r.URL.Query().Get("price"), 64)
		if err != nil {
			http.Error(w, "bad price", http.StatusBadRequest)
			return
		}
		UpdatePrice(sku, price)
		w.WriteHeader(http.StatusNoContent)
	default:
		http.Error(w, "method not allowed", http.StatusMethodNotAllowed)
	}
}
