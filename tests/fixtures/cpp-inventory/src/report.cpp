#include "report.hpp"

#include <iomanip>
#include <sstream>

namespace inv {

const std::map<std::string, Metric>& metric_columns() {
    static const std::map<std::string, Metric> columns = {
        {"on_hand", [](const Inventory& stock, const std::string& sku) -> long {
             return stock.get(sku).quantity;
         }},
        {"reserved", [](const Inventory& stock, const std::string& sku) -> long {
             return stock.get(sku).reserved;
         }},
        {"available", &Inventory::available},
        {"value_cents", [](const Inventory& stock, const std::string& sku) {
             return stock.available(sku) * stock.get(sku).price_cents;
         }},
    };
    return columns;
}

std::vector<std::string> parse_columns(const std::string& spec) {
    std::vector<std::string> names;
    std::stringstream in(spec);
    std::string name;
    while (std::getline(in, name, ',')) {
        if (!name.empty()) {
            names.push_back(name);
        }
    }
    return names;
}

void write_report(std::ostream& out, const Inventory& inventory,
                  const std::vector<std::string>& columns) {
    if (columns.empty()) {
        throw InventoryError(InventoryError::Code::invalid, "no report columns");
    }
    const auto& metrics = metric_columns();
    for (const std::string& column : columns) {
        if (column != "sku" && column != "name" && metrics.count(column) == 0) {
            throw InventoryError(InventoryError::Code::invalid, "unknown column " + column);
        }
    }

    auto cell = [&out](const std::string& column, const std::string& text, bool first) {
        if (!first) {
            out << ' ';
        }
        if (column == "sku") {
            out << std::left << std::setw(12) << text;
        } else if (column == "name") {
            out << std::left << std::setw(20) << text;
        } else {
            out << std::right << std::setw(11) << text;
        }
    };

    for (std::size_t i = 0; i < columns.size(); ++i) {
        cell(columns[i], columns[i], i == 0);
    }
    out << '\n';
    for (const auto& entry : inventory.items()) {
        const Item& item = entry.second;
        for (std::size_t i = 0; i < columns.size(); ++i) {
            const std::string& column = columns[i];
            std::string text;
            if (column == "sku") {
                text = item.sku;
            } else if (column == "name") {
                text = item.name;
            } else {
                text = std::to_string(metrics.at(column)(inventory, item.sku));
            }
            cell(column, text, i == 0);
        }
        out << '\n';
    }
}

}  // namespace inv
