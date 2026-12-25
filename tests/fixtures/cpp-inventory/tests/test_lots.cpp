#include <sstream>

#include <gtest/gtest.h>

#include "inventory.hpp"

using inv::Date;
using inv::Lot;
using inv::LotTracker;

TEST(Date, ParsesIsoDates) {
    Date d = Date::parse("2026-02-28");
    EXPECT_EQ(d.year, 2026);
    EXPECT_EQ(d.month, 2);
    EXPECT_EQ(d.day, 28);
    EXPECT_EQ(d.str(), "2026-02-28");
    EXPECT_THROW(Date::parse("2026-2-28"), inv::InventoryError);
    EXPECT_THROW(Date::parse("2026-13-01"), inv::InventoryError);
}

TEST(Date, OrdersByYearMonthDay) {
    EXPECT_TRUE(Date::parse("2025-12-31") < Date::parse("2026-01-01"));
    EXPECT_FALSE(Date::parse("2026-01-01") < Date::parse("2026-01-01"));
    EXPECT_TRUE(Date::parse("2026-01-01") == (Date{2026, 1, 1}));
}

TEST(LotTracker, SumsQuantityPerSku) {
    LotTracker lots;
    lots.add({"MILK-1L", "M-0412", 24, Date{2026, 3, 2}});
    lots.add({"MILK-1L", "M-0419", 36, Date{2026, 3, 9}});
    lots.add({"EGGS-12", "E-0410", 10, Date{2026, 3, 20}});
    EXPECT_EQ(lots.quantity("MILK-1L"), 60);
    EXPECT_EQ(lots.quantity("BREAD"), 0);
}

TEST(LotTracker, ExpireDropsOldLots) {
    LotTracker lots;
    lots.add({"EGGS-12", "E-0410", 10, Date{2026, 3, 20}});
    lots.add({"MILK-1L", "M-0301", 12, Date{2026, 2, 27}});
    lots.add({"MILK-1L", "M-0412", 24, Date{2026, 3, 2}});

    EXPECT_EQ(lots.expire(Date{2026, 3, 1}), 1u);
    ASSERT_EQ(lots.lots().size(), 2u);
    EXPECT_EQ(lots.lots()[0].lot_id, "E-0410");
    EXPECT_EQ(lots.lots()[1].lot_id, "M-0412");
}

TEST(LotTracker, ExpireKeepsLotsExpiringToday) {
    LotTracker lots;
    lots.add({"MILK-1L", "M-0412", 24, Date{2026, 3, 2}});
    EXPECT_EQ(lots.expire(Date{2026, 3, 2}), 0u);
    EXPECT_EQ(lots.lots().size(), 1u);
}

TEST(LoadLots, ReadsRows) {
    std::istringstream csv("sku,lot,quantity,expires\n"
                           "MILK-1L,M-0412,24,2026-03-02\n");
    LotTracker lots = inv::load_lots(csv);
    ASSERT_EQ(lots.lots().size(), 1u);
    EXPECT_EQ(lots.lots()[0].expires, (Date{2026, 3, 2}));
}

TEST(LoadLots, RejectsBadDates) {
    std::istringstream csv("sku,lot,quantity,expires\n"
                           "MILK-1L,M-0412,24,02/03/2026\n");
    EXPECT_THROW(inv::load_lots(csv), inv::InventoryError);
}
