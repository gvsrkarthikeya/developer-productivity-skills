#include "inventory.hpp"

#include <utility>

namespace inv {

InventoryError::InventoryError(Code code, const std::string& message)
    : std::runtime_error(message), code_(code) {}

namespace {

Item& lookup(std::map<std::string, Item>& items, const std::string& sku) {
    auto it = items.find(sku);
    if (it == items.end()) {
        throw InventoryError(InventoryError::Code::not_found, "unknown SKU " + sku);
    }
    return it->second;
}

}  // namespace

void Inventory::add(Item item) {
    if (item.sku.empty()) {
        throw InventoryError(InventoryError::Code::invalid, "empty SKU");
    }
    if (item.quantity < 0 || item.reserved < 0 || item.price_cents < 0 ||
        item.reserved > item.quantity) {
        throw InventoryError(InventoryError::Code::invalid, "bad numbers for " + item.sku);
    }
    if (items_.count(item.sku) != 0) {
        throw InventoryError(InventoryError::Code::duplicate, "duplicate SKU " + item.sku);
    }
    std::string key = item.sku;
    items_.emplace(std::move(key), std::move(item));
}

const Item* Inventory::find(const std::string& sku) const noexcept {
    auto it = items_.find(sku);
    return it == items_.end() ? nullptr : &it->second;
}

const Item& Inventory::get(const std::string& sku) const {
    const Item* item = find(sku);
    if (item == nullptr) {
        throw InventoryError(InventoryError::Code::not_found, "unknown SKU " + sku);
    }
    return *item;
}

void Inventory::adjust(const std::string& sku, int delta) {
    Item& item = lookup(items_, sku);
    if (item.quantity + delta < item.reserved) {
        throw InventoryError(InventoryError::Code::invalid, "not enough stock for " + sku);
    }
    item.quantity += delta;
}

void Inventory::reserve(const std::string& sku, int count) {
    if (count < 0 || count > available(sku)) {
        throw InventoryError(InventoryError::Code::invalid, "cannot reserve for " + sku);
    }
    lookup(items_, sku).reserved += count;
}

int Inventory::available(const std::string& sku) const {
    const Item& item = get(sku);
    return item.quantity - item.reserved;
}

std::vector<const Item*> Inventory::low_stock(int threshold) const {
    std::vector<const Item*> result;
    for (const auto& entry : items_) {
        if (available(entry.first) <= threshold) {
            result.push_back(&entry.second);
        }
    }
    return result;
}

}  // namespace inv
