// Command ordersd serves the bakery's click-and-collect orders API.
package main

import (
	"flag"
	"log"
	"net/http"
	"time"

	"example.com/orders/internal/api"
	"example.com/orders/internal/config"
	"example.com/orders/internal/orders"
	"example.com/orders/internal/pricing"
)

func main() {
	path := flag.String("config", "config/orders.json", "path to the settings file")
	flag.Parse()

	cfg, err := config.Load(*path)
	if err != nil {
		log.Fatal(err)
	}
	svc := orders.NewService(orders.DefaultMenu(), orders.NewSlotBook(cfg.SlotCapacity), pricing.DefaultOptions())
	handler := api.NewServer(svc, cfg.APIKey)

	srv := &http.Server{Addr: cfg.Listen, Handler: handler, ReadHeaderTimeout: 5 * time.Second}
	log.Printf("orders listening on %s", cfg.Listen)
	log.Fatal(srv.ListenAndServe())
}
