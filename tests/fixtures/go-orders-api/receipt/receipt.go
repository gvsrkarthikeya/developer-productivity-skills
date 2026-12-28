// Package receipt is the client the shop's till uses to print a receipt for
// a placed order.
package receipt

import (
	"context"
	"encoding/json"
	"fmt"
	"net/http"
	"net/url"
	"strings"
)

// Client fetches orders from the orders API.
type Client struct {
	BaseURL string
	HTTP    *http.Client
}

type order struct {
	ID       string `json:"id"`
	Customer string `json:"customer"`
	Lines    []struct {
		Item string `json:"item"`
		Qty  int    `json:"qty"`
	} `json:"lines"`
	Total int `json:"total_cents"`
}

// Print fetches order id and returns its receipt text.
func (c *Client) Print(ctx context.Context, id string) (string, error) {
	req, err := http.NewRequestWithContext(ctx, http.MethodGet, c.BaseURL+"/orders/"+url.PathEscape(id), nil)
	if err != nil {
		return "", err
	}
	hc := c.HTTP
	if hc == nil {
		hc = http.DefaultClient
	}
	resp, err := hc.Do(req)
	if err != nil {
		return "", err
	}
	defer resp.Body.Close()
	if resp.StatusCode != http.StatusOK {
		return "", fmt.Errorf("receipt: order %s: %s", id, resp.Status)
	}
	var o order
	if err := json.NewDecoder(resp.Body).Decode(&o); err != nil {
		return "", fmt.Errorf("receipt: order %s: %w", id, err)
	}
	return format(o), nil
}

func format(o order) string {
	var b strings.Builder
	fmt.Fprintf(&b, "Order %s for %s\n", o.ID, o.Customer)
	for _, l := range o.Lines {
		fmt.Fprintf(&b, "  %2d x %s\n", l.Qty, l.Item)
	}
	fmt.Fprintf(&b, "Total: £%d.%02d\n", o.Total/100, o.Total%100)
	return b.String()
}
