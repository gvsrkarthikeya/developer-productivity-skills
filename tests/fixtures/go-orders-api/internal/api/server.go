// Package api serves the orders service over HTTP.
package api

import (
	"crypto/subtle"
	"encoding/json"
	"errors"
	"net/http"

	"example.com/orders/internal/orders"
)

// Server routes HTTP requests to the orders service.
type Server struct {
	svc    *orders.Service
	apiKey string
	mux    *http.ServeMux
}

// NewServer returns a handler for svc. Requests that change orders must send
// apiKey in the X-Api-Key header.
func NewServer(svc *orders.Service, apiKey string) *Server {
	s := &Server{svc: svc, apiKey: apiKey, mux: http.NewServeMux()}
	s.mux.HandleFunc("GET /menu", s.menu)
	s.mux.HandleFunc("POST /orders", s.requireKey(s.placeOrder))
	s.mux.HandleFunc("GET /orders/{id}", s.getOrder)
	s.mux.HandleFunc("POST /orders/{id}/collect", s.requireKey(s.collect))
	return s
}

func (s *Server) ServeHTTP(w http.ResponseWriter, r *http.Request) {
	s.mux.ServeHTTP(w, r)
}

type errorBody struct {
	Error  string            `json:"error"`
	Fields map[string]string `json:"fields,omitempty"`
}

func writeJSON(w http.ResponseWriter, status int, v any) {
	w.Header().Set("Content-Type", "application/json")
	w.WriteHeader(status)
	json.NewEncoder(w).Encode(v)
}

func (s *Server) requireKey(next http.HandlerFunc) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		got := r.Header.Get("X-Api-Key")
		if got == "" || subtle.ConstantTimeCompare([]byte(got), []byte(s.apiKey)) != 1 {
			writeJSON(w, http.StatusUnauthorized, errorBody{Error: "missing or invalid API key"})
			return
		}
		next(w, r)
	}
}

func (s *Server) menu(w http.ResponseWriter, r *http.Request) {
	writeJSON(w, http.StatusOK, s.svc.Menu().Items())
}

func (s *Server) placeOrder(w http.ResponseWriter, r *http.Request) {
	var n orders.NewOrder
	dec := json.NewDecoder(http.MaxBytesReader(w, r.Body, 64<<10))
	dec.DisallowUnknownFields()
	if err := dec.Decode(&n); err != nil {
		writeJSON(w, http.StatusBadRequest, errorBody{Error: "malformed JSON body"})
		return
	}
	o, err := s.svc.Place(n)
	var invalid *orders.ValidationError
	var full *orders.SlotError
	switch {
	case err == nil:
		w.Header().Set("Location", "/orders/"+o.ID)
		writeJSON(w, http.StatusCreated, o)
	case errors.As(err, &invalid):
		writeJSON(w, http.StatusBadRequest, errorBody{Error: "invalid order", Fields: invalid.Fields})
	case errors.As(err, &full):
		writeJSON(w, http.StatusConflict, errorBody{
			Error:  "pickup slot is full",
			Fields: map[string]string{"pickup_slot": n.PickupSlot},
		})
	default:
		writeJSON(w, http.StatusInternalServerError, errorBody{Error: "internal error"})
	}
}

func (s *Server) getOrder(w http.ResponseWriter, r *http.Request) {
	o, err := s.svc.Get(r.PathValue("id"))
	if err != nil {
		writeJSON(w, http.StatusNotFound, errorBody{Error: "order not found"})
		return
	}
	writeJSON(w, http.StatusOK, o)
}

func (s *Server) collect(w http.ResponseWriter, r *http.Request) {
	o, err := s.svc.Collect(r.PathValue("id"))
	switch {
	case errors.Is(err, orders.ErrNotFound):
		writeJSON(w, http.StatusNotFound, errorBody{Error: "order not found"})
	case errors.Is(err, orders.ErrAlreadyCollected):
		writeJSON(w, http.StatusConflict, errorBody{Error: "order already collected"})
	case err != nil:
		writeJSON(w, http.StatusInternalServerError, errorBody{Error: "internal error"})
	default:
		writeJSON(w, http.StatusOK, o)
	}
}
