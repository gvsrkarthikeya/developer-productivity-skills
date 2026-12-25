package receipt

import (
	"context"
	"net/http"
	"net/http/httptest"
	"testing"
)

func TestPrint(t *testing.T) {
	ts := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.URL.Path != "/orders/B-0042" {
			http.NotFound(w, r)
			return
		}
		w.Write([]byte(`{"id":"B-0042","customer":"Ada","lines":[{"item":"CROISSANT","qty":2},` +
			`{"item":"OAT-LATTE","qty":1}],"subtotal_cents":870,"total_cents":1039,"status":"placed"}`))
	}))
	defer ts.Close()

	c := &Client{BaseURL: ts.URL}
	got, err := c.Print(context.Background(), "B-0042")
	if err != nil {
		t.Fatal(err)
	}
	want := "Order B-0042 for Ada\n   2 x CROISSANT\n   1 x OAT-LATTE\nTotal: £10.39\n"
	if got != want {
		t.Fatalf("got\n%s\nwant\n%s", got, want)
	}
	if _, err := c.Print(context.Background(), "B-0001"); err == nil {
		t.Fatal("want an error for an unknown order")
	}
}
