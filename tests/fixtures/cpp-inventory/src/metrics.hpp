// Stock figures that work with any store exposing available(sku).
#pragma once

#include <map>
#include <string>
#include <vector>

namespace inv {

template <typename Store>
long total_available(const Store& store, const std::vector<std::string>& skus) {
    long total = 0;
    for (const std::string& sku : skus) {
        total += store.available(sku);
    }
    return total;
}

// SKUs whose available stock is below the wanted amount, with the shortfall.
template <typename Store>
std::map<std::string, int> shortfalls(const Store& store, const std::map<std::string, int>& wanted) {
    std::map<std::string, int> missing;
    for (const auto& entry : wanted) {
        int have = store.available(entry.first);
        if (have < entry.second) {
            missing[entry.first] = entry.second - have;
        }
    }
    return missing;
}

}  // namespace inv
