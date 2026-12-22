// Public interface of the inventory library.
#pragma once

#include <cstddef>
#include <istream>
#include <map>
#include <stdexcept>
#include <string>
#include <vector>

namespace inv {

class InventoryError : public std::runtime_error {
public:
    enum class Code { not_found, duplicate, invalid };

    InventoryError(Code code, const std::string& message);
    Code code() const noexcept { return code_; }

private:
    Code code_;
};

struct Item {
    std::string sku;
    std::string name;
    int quantity = 0;   // units in the warehouse
    int reserved = 0;   // units promised to open orders
    long price_cents = 0;
};

// Items keyed by SKU. Pointers and references to items stay valid until the
// Inventory is destroyed (items are never removed).
class Inventory {
public:
    // Throws InventoryError: duplicate if the SKU exists, invalid if the SKU
    // is empty, a number is negative or reserved exceeds quantity.
    void add(Item item);

    // nullptr when the SKU is unknown.
    const Item* find(const std::string& sku) const noexcept;

    // Throws InventoryError(not_found) when the SKU is unknown.
    const Item& get(const std::string& sku) const;

    // Adds delta (may be negative) to quantity. Throws not_found, or invalid
    // if quantity would drop below reserved.
    void adjust(const std::string& sku, int delta);

    // Moves count units to reserved. Throws not_found, or invalid if count is
    // negative or more than available(sku).
    void reserve(const std::string& sku, int count);

    // quantity - reserved. Throws not_found.
    int available(const std::string& sku) const;

    // Items with available() <= threshold, in SKU order.
    std::vector<const Item*> low_stock(int threshold) const;

    std::size_t size() const noexcept { return items_.size(); }
    const std::map<std::string, Item>& items() const noexcept { return items_; }

private:
    std::map<std::string, Item> items_;
};

struct Date {
    int year = 0;
    int month = 0;
    int day = 0;

    // Parses YYYY-MM-DD. Throws InventoryError(invalid).
    static Date parse(const std::string& text);
    std::string str() const;
};

bool operator<(const Date& a, const Date& b);
bool operator==(const Date& a, const Date& b);

struct Lot {
    std::string sku;
    std::string lot_id;
    int quantity = 0;
    Date expires;
};

// Batches of perishable stock, kept in the order they were added.
class LotTracker {
public:
    void add(Lot lot);

    // Drops every lot that expires before today and returns how many were
    // dropped.
    std::size_t expire(const Date& today);

    // Units of sku across all lots.
    int quantity(const std::string& sku) const;

    const std::vector<Lot>& lots() const noexcept { return lots_; }

private:
    std::vector<Lot> lots_;
};

struct ReorderPolicy {
    int reorder_point = 0;  // reorder when available <= reorder_point
    int target = 0;         // stock level to order up to
    int pack_size = 1;      // orders are whole packs
    int max_order = 0;      // largest order in units; 0 means no limit
};

// Units to order for an item with the given available stock. Throws
// InventoryError(invalid) if pack_size is not positive.
int reorder_quantity(int available, const ReorderPolicy& policy);

// CSV loaders. The first line is a header and is skipped. Throws
// InventoryError(invalid) naming the line for a malformed row; add() errors
// propagate unchanged.
//   stock: sku,name,quantity,reserved,price_cents
//   lots:  sku,lot,quantity,expires (YYYY-MM-DD)
Inventory load_stock(std::istream& in);
LotTracker load_lots(std::istream& in);

}  // namespace inv
