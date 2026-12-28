// Tabular stock report with configurable columns.
#pragma once

#include <functional>
#include <map>
#include <ostream>
#include <string>
#include <vector>

#include "inventory.hpp"

namespace inv {

using Metric = std::function<long(const Inventory&, const std::string& sku)>;

// Numeric report columns by name.
const std::map<std::string, Metric>& metric_columns();

// Writes a header line and one line per item. Columns are "sku", "name" or a
// metric_columns() name. Throws InventoryError(invalid) for an unknown or
// empty column list.
void write_report(std::ostream& out, const Inventory& inventory,
                  const std::vector<std::string>& columns);

// Splits "a,b,c" into column names.
std::vector<std::string> parse_columns(const std::string& spec);

}  // namespace inv
