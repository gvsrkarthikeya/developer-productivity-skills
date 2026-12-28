#include "inventory.hpp"

#include <cstdio>
#include <tuple>
#include <utility>

namespace inv {

Date Date::parse(const std::string& text) {
    Date date;
    char tail = 0;
    if (text.size() != 10 ||
        std::sscanf(text.c_str(), "%4d-%2d-%2d%c", &date.year, &date.month, &date.day, &tail) != 3 ||
        date.month < 1 || date.month > 12 || date.day < 1 || date.day > 31) {
        throw InventoryError(InventoryError::Code::invalid, "bad date '" + text + "'");
    }
    return date;
}

std::string Date::str() const {
    char buf[16];
    std::snprintf(buf, sizeof buf, "%04d-%02d-%02d", year, month, day);
    return buf;
}

bool operator<(const Date& a, const Date& b) {
    return std::tie(a.year, a.month, a.day) < std::tie(b.year, b.month, b.day);
}

bool operator==(const Date& a, const Date& b) {
    return std::tie(a.year, a.month, a.day) == std::tie(b.year, b.month, b.day);
}

void LotTracker::add(Lot lot) {
    if (lot.sku.empty() || lot.lot_id.empty() || lot.quantity < 0) {
        throw InventoryError(InventoryError::Code::invalid, "bad lot '" + lot.lot_id + "'");
    }
    lots_.push_back(std::move(lot));
}

std::size_t LotTracker::expire(const Date& today) {
    std::size_t dropped = 0;
    for (auto it = lots_.begin(); it != lots_.end(); ++it) {
        if (it->expires < today) {
            lots_.erase(it);
            ++dropped;
        }
    }
    return dropped;
}

int LotTracker::quantity(const std::string& sku) const {
    int total = 0;
    for (const Lot& lot : lots_) {
        if (lot.sku == sku) {
            total += lot.quantity;
        }
    }
    return total;
}

}  // namespace inv
