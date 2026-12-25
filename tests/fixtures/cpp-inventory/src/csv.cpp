#include "inventory.hpp"

#include <sstream>
#include <utility>

namespace inv {

namespace {

std::vector<std::string> split(const std::string& line) {
    std::vector<std::string> fields;
    std::stringstream in(line);
    std::string field;
    while (std::getline(in, field, ',')) {
        fields.push_back(field);
    }
    return fields;
}

[[noreturn]] void bad_line(int number, const std::string& why) {
    throw InventoryError(InventoryError::Code::invalid,
                         "line " + std::to_string(number) + ": " + why);
}

long to_number(const std::string& text, int line) {
    std::size_t used = 0;
    long value = 0;
    try {
        value = std::stol(text, &used);
    } catch (const std::exception&) {
        bad_line(line, "not a number '" + text + "'");
    }
    if (used != text.size()) {
        bad_line(line, "not a number '" + text + "'");
    }
    return value;
}

// Calls row(fields, line_number) for every line after the header.
template <typename Row>
void read_rows(std::istream& in, std::size_t columns, Row row) {
    std::string line;
    int number = 0;
    while (std::getline(in, line)) {
        ++number;
        if (number == 1 || line.empty()) {
            continue;
        }
        std::vector<std::string> fields = split(line);
        if (fields.size() != columns) {
            bad_line(number, "expected " + std::to_string(columns) + " fields");
        }
        row(fields, number);
    }
}

}  // namespace

Inventory load_stock(std::istream& in) {
    Inventory inventory;
    read_rows(in, 5, [&](std::vector<std::string>& f, int line) {
        Item item;
        item.sku = std::move(f[0]);
        item.name = std::move(f[1]);
        item.quantity = static_cast<int>(to_number(f[2], line));
        item.reserved = static_cast<int>(to_number(f[3], line));
        item.price_cents = to_number(f[4], line);
        inventory.add(std::move(item));
    });
    return inventory;
}

LotTracker load_lots(std::istream& in) {
    LotTracker tracker;
    read_rows(in, 4, [&](std::vector<std::string>& f, int line) {
        Lot lot;
        lot.sku = std::move(f[0]);
        lot.lot_id = std::move(f[1]);
        lot.quantity = static_cast<int>(to_number(f[2], line));
        try {
            lot.expires = Date::parse(f[3]);
        } catch (const InventoryError& e) {
            bad_line(line, e.what());
        }
        tracker.add(std::move(lot));
    });
    return tracker;
}

}  // namespace inv
