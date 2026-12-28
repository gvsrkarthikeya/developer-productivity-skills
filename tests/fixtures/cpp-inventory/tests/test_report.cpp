#include <sstream>

#include <gtest/gtest.h>

#include "report.hpp"

using inv::Inventory;

namespace {

Inventory sample() {
    Inventory stock;
    stock.add({"DRL-18V", "Cordless drill", 12, 2, 8999});
    stock.add({"SAW-HAND", "Hand saw", 3, 0, 1899});
    return stock;
}

}  // namespace

TEST(Report, ParsesColumnList) {
    EXPECT_EQ(inv::parse_columns("sku,,available"),
              (std::vector<std::string>{"sku", "available"}));
    EXPECT_TRUE(inv::parse_columns("").empty());
}

TEST(Report, WritesHeaderAndRows) {
    std::ostringstream out;
    inv::write_report(out, sample(), {"sku", "on_hand", "available"});
    EXPECT_EQ(out.str(),
              "sku              on_hand   available\n"
              "DRL-18V               12          10\n"
              "SAW-HAND               3           3\n");
}

TEST(Report, ValueColumnUsesAvailableUnits) {
    std::ostringstream out;
    inv::write_report(out, sample(), {"value_cents"});
    EXPECT_EQ(out.str(),
              "value_cents\n"
              "      89990\n"
              "       5697\n");
}

TEST(Report, RejectsUnknownColumns) {
    std::ostringstream out;
    EXPECT_THROW(inv::write_report(out, sample(), {"sku", "qty"}), inv::InventoryError);
    EXPECT_THROW(inv::write_report(out, sample(), {}), inv::InventoryError);
    EXPECT_TRUE(out.str().empty());
}
