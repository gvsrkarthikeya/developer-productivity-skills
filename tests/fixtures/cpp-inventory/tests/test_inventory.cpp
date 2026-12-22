#include <sstream>

#include <gtest/gtest.h>

#include "inventory.hpp"

using inv::Inventory;
using inv::InventoryError;
using inv::Item;

namespace {

Inventory sample() {
    Inventory stock;
    stock.add({"DRL-18V", "Cordless drill", 12, 2, 8999});
    stock.add({"SAW-HAND", "Hand saw", 3, 0, 1899});
    stock.add({"TAPE-5M", "Tape measure 5 m", 40, 35, 599});
    return stock;
}

InventoryError::Code code_of(void (*action)(Inventory&), Inventory stock) {
    try {
        action(stock);
    } catch (const InventoryError& e) {
        return e.code();
    }
    ADD_FAILURE() << "no exception";
    return InventoryError::Code::invalid;
}

}  // namespace

TEST(Inventory, FindsItemsBySku) {
    Inventory stock = sample();
    ASSERT_NE(stock.find("SAW-HAND"), nullptr);
    EXPECT_EQ(stock.find("SAW-HAND")->name, "Hand saw");
    EXPECT_EQ(stock.find("NOPE"), nullptr);
    EXPECT_EQ(stock.size(), 3u);
}

TEST(Inventory, GetThrowsForUnknownSku) {
    Inventory stock = sample();
    EXPECT_EQ(stock.get("DRL-18V").price_cents, 8999);
    EXPECT_THROW(stock.get("NOPE"), InventoryError);
}

TEST(Inventory, RejectsBadItems) {
    Inventory stock = sample();
    EXPECT_EQ(code_of([](Inventory& s) { s.add({"SAW-HAND", "Again", 1, 0, 1}); }, stock),
              InventoryError::Code::duplicate);
    EXPECT_EQ(code_of([](Inventory& s) { s.add({"", "No SKU", 1, 0, 1}); }, stock),
              InventoryError::Code::invalid);
    EXPECT_EQ(code_of([](Inventory& s) { s.add({"X-1", "Over", 1, 2, 1}); }, stock),
              InventoryError::Code::invalid);
}

TEST(Inventory, AvailableSubtractsReserved) {
    Inventory stock = sample();
    EXPECT_EQ(stock.available("DRL-18V"), 10);
    stock.reserve("DRL-18V", 4);
    EXPECT_EQ(stock.available("DRL-18V"), 6);
    EXPECT_THROW(stock.reserve("DRL-18V", 7), InventoryError);
}

TEST(Inventory, AdjustKeepsReservedUnits) {
    Inventory stock = sample();
    stock.adjust("TAPE-5M", -5);
    EXPECT_EQ(stock.get("TAPE-5M").quantity, 35);
    EXPECT_EQ(code_of([](Inventory& s) { s.adjust("TAPE-5M", -6); }, stock),
              InventoryError::Code::invalid);
    EXPECT_EQ(code_of([](Inventory& s) { s.adjust("NOPE", 1); }, stock),
              InventoryError::Code::not_found);
}

TEST(Inventory, LowStockUsesAvailableUnits) {
    Inventory stock = sample();
    std::vector<const Item*> low = stock.low_stock(5);
    ASSERT_EQ(low.size(), 2u);
    EXPECT_EQ(low[0]->sku, "SAW-HAND");
    EXPECT_EQ(low[1]->sku, "TAPE-5M");
}

TEST(LoadStock, ReadsRowsAfterTheHeader) {
    std::istringstream csv("sku,name,quantity,reserved,price_cents\n"
                           "DRL-18V,Cordless drill,12,2,8999\n"
                           "\n"
                           "SAW-HAND,Hand saw,3,0,1899\n");
    Inventory stock = inv::load_stock(csv);
    EXPECT_EQ(stock.size(), 2u);
    EXPECT_EQ(stock.available("DRL-18V"), 10);
}

TEST(LoadStock, NamesTheBadLine) {
    std::istringstream csv("sku,name,quantity,reserved,price_cents\n"
                           "DRL-18V,Cordless drill,12,2,8999\n"
                           "SAW-HAND,Hand saw,three,0,1899\n");
    try {
        inv::load_stock(csv);
        FAIL() << "no exception";
    } catch (const InventoryError& e) {
        EXPECT_STREQ(e.what(), "line 3: not a number 'three'");
    }
}
