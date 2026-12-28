package api

import (
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	"example.com/orders/internal/orders"
	"example.com/orders/internal/pricing"
)

const testKey = "test-key"

func newTestServer() *Server {
	svc := orders.NewService(orders.DefaultMenu(), orders.NewSlotBook(24), pricing.DefaultOptions())
	return NewServer(svc, testKey)
}

func do(s *Server, method, path, key, body string) *httptest.ResponseRecorder {
	req := httptest.NewRequest(method, path, strings.NewReader(body))
	if key != "" {
		req.Header.Set("X-Api-Key", key)
	}
	rec := httptest.NewRecorder()
	s.ServeHTTP(rec, req)
	return rec
}

func TestMenuIsSortedByCode(t *testing.T) {
	rec := do(newTestServer(), "GET", "/menu", "", "")
	var items []orders.Item
	if err := json.Unmarshal(rec.Body.Bytes(), &items); err != nil || rec.Code != 200 {
		t.Fatalf("%d %s", rec.Code, rec.Body)
	}
	if len(items) != 6 || items[0].Code != "CINNAMON-BUN" || items[5].Code != "SOURDOUGH" {
		t.Fatalf("got %+v", items)
	}
}

func TestPlaceOrderNeedsTheKey(t *testing.T) {
	s := newTestServer()
	body := `{"customer":"Ada","lines":[{"item":"CROISSANT","qty":1}]}`
	for _, key := range []string{"", "wrong"} {
		if rec := do(s, "POST", "/orders", key, body); rec.Code != http.StatusUnauthorized {
			t.Fatalf("key %q: %d %s", key, rec.Code, rec.Body)
		}
	}
}

func TestPlaceAndFetchAnOrder(t *testing.T) {
	s := newTestServer()
	rec := do(s, "POST", "/orders", testKey,
		`{"customer":"Ada","lines":[{"item":"CROISSANT","qty":2},{"item":"FLAT-WHITE","qty":1}]}`)
	if rec.Code != http.StatusCreated || rec.Header().Get("Location") != "/orders/B-0001" {
		t.Fatalf("%d %v %s", rec.Code, rec.Header(), rec.Body)
	}
	if !strings.Contains(rec.Body.String(), `"total_cents":994`) {
		t.Fatalf("body %s", rec.Body)
	}
	rec = do(s, "GET", "/orders/B-0001", "", "")
	var o orders.Order
	if err := json.Unmarshal(rec.Body.Bytes(), &o); err != nil || rec.Code != 200 || o.Customer != "Ada" {
		t.Fatalf("%d %s", rec.Code, rec.Body)
	}
	if rec := do(s, "GET", "/orders/B-0002", "", ""); rec.Code != http.StatusNotFound {
		t.Fatalf("unknown order: %d", rec.Code)
	}
}

func TestPlaceOrderRejectsBadInput(t *testing.T) {
	s := newTestServer()
	cases := map[string]string{
		`{"customer":"Ada"`: "malformed JSON body",
		`{"customer":"Ada","lines":[{"item":"CROISSANT","qty":1}],"note":"x"}`: "malformed JSON body",
		`{"customer":"","lines":[{"item":"CROISSANT","qty":49}]}`:              `"lines[0].qty":"between 1 and 48"`,
	}
	for body, want := range cases {
		rec := do(s, "POST", "/orders", testKey, body)
		if rec.Code != http.StatusBadRequest || !strings.Contains(rec.Body.String(), want) {
			t.Errorf("%s: %d %s", body, rec.Code, rec.Body)
		}
	}
}

func TestCollectAnOrder(t *testing.T) {
	s := newTestServer()
	do(s, "POST", "/orders", testKey, `{"customer":"Lin","lines":[{"item":"QUICHE","qty":1}]}`)
	if rec := do(s, "POST", "/orders/B-0001/collect", testKey, ""); rec.Code != 200 ||
		!strings.Contains(rec.Body.String(), `"status":"collected"`) {
		t.Fatalf("%d %s", rec.Code, rec.Body)
	}
	if rec := do(s, "POST", "/orders/B-0001/collect", testKey, ""); rec.Code != http.StatusConflict {
		t.Fatalf("second collect: %d", rec.Code)
	}
	if rec := do(s, "POST", "/orders/B-0404/collect", testKey, ""); rec.Code != http.StatusNotFound {
		t.Fatalf("unknown order: %d", rec.Code)
	}
}
