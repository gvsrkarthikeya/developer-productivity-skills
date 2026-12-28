#include <map>
#include <string>

#include <gtest/gtest.h>

#include "inventory.hpp"
#include "metrics.hpp"

namespace {

// Stand-in store for the warehouse management system's stock feed.
struct FeedStore {
    std::map<std::string, int> units;
    int available(const std::string& sku) const {
        auto it = units.find(sku);
        return it == units.end() ? 0 : it->second;
    }
};

}  // namespace

TEST(Metrics, TotalsAvailableUnits) {
    FeedStore feed{{{"DRL-18V", 7}, {"SAW-HAND", 2}}};
    EXPECT_EQ(inv::total_available(feed, {"DRL-18V", "SAW-HAND", "NOPE"}), 9);
}

TEST(Metrics, ReportsShortfalls) {
    FeedStore feed{{{"DRL-18V", 7}, {"SAW-HAND", 2}}};
    auto missing = inv::shortfalls(feed, {{"DRL-18V", 5}, {"SAW-HAND", 6}});
    EXPECT_EQ(missing, (std::map<std::string, int>{{"SAW-HAND", 4}}));
}

TEST(Metrics, WorksWithInventory) {
    inv::Inventory stock;
    stock.add({"DRL-18V", "Cordless drill", 12, 2, 8999});
    stock.add({"SAW-HAND", "Hand saw", 3, 0, 1899});
    EXPECT_EQ(inv::total_available(stock, {"DRL-18V", "SAW-HAND"}), 13);
}
