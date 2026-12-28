// Package pricing works out what an order costs.
package pricing

import "errors"

// Line is one priced line of an order.
type Line struct {
	UnitCents int
	Qty       int
}

// Options are the shop's pricing rules.
type Options struct {
	// MultiBuyQty is the quantity from which a line gets the multi-buy
	// discount. Zero turns the discount off.
	MultiBuyQty     int
	MultiBuyPercent int
	// PackagingCents is charged when the subtotal is below FreePackagingFrom.
	PackagingCents    int
	FreePackagingFrom int
	// VATBasisPoints is the VAT rate in hundredths of a percent (1250 = 12.5%).
	VATBasisPoints int
}

// DefaultOptions returns the rules the shop uses today.
func DefaultOptions() Options {
	return Options{
		MultiBuyQty:       12,
		MultiBuyPercent:   15,
		PackagingCents:    60,
		FreePackagingFrom: 2000,
		VATBasisPoints:    1250,
	}
}

// Breakdown is the price of an order. All amounts are in cents.
type Breakdown struct {
	SubtotalCents  int
	PackagingCents int
	VATCents       int
	TotalCents     int
}

var (
	ErrNoLines  = errors.New("pricing: an order needs at least one line")
	ErrQuantity = errors.New("pricing: quantity must be at least 1")
)

// Quote prices the lines. The multi-buy discount applies per line, VAT is
// charged on the discounted subtotal, and packaging carries no VAT.
func Quote(lines []Line, o Options) (Breakdown, error) {
	if len(lines) == 0 {
		return Breakdown{}, ErrNoLines
	}
	var b Breakdown
	for _, l := range lines {
		if l.Qty < 1 {
			return Breakdown{}, ErrQuantity
		}
		amount := l.UnitCents * l.Qty
		if o.MultiBuyQty > 0 && l.Qty >= o.MultiBuyQty {
			amount -= amount * o.MultiBuyPercent / 100
		}
		b.SubtotalCents += amount
	}
	if b.SubtotalCents < o.FreePackagingFrom {
		b.PackagingCents = o.PackagingCents
	}
	b.VATCents = (b.SubtotalCents*o.VATBasisPoints + 5000) / 10000
	b.TotalCents = b.SubtotalCents + b.PackagingCents + b.VATCents
	return b, nil
}
