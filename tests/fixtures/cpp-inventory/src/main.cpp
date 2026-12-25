// inv-cli: stock reports for the warehouse team.
#include <fstream>
#include <iostream>
#include <map>
#include <string>
#include <vector>

#include "inventory.hpp"
#include "metrics.hpp"
#include "report.hpp"

namespace {

using Settings = std::map<std::string, std::string>;

const Settings kDefaults = {
    {"low_stock_threshold", "5"},
    {"report_columns", "sku,name,available"},
    {"reorder_point", "5"},
    {"reorder_target", "40"},
    {"reorder_pack_size", "12"},
    {"reorder_max_order", "0"},
};

std::string trim(const std::string& s) {
    auto begin = s.find_first_not_of(" \t\r");
    if (begin == std::string::npos) {
        return "";
    }
    auto end = s.find_last_not_of(" \t\r");
    return s.substr(begin, end - begin + 1);
}

// key = value lines; '#' starts a comment. A missing file keeps the defaults.
Settings load_settings(const std::string& path) {
    Settings settings = kDefaults;
    std::ifstream in(path);
    if (!in) {
        std::cerr << "warning: cannot read " << path << ", using defaults\n";
        return settings;
    }
    std::string line;
    while (std::getline(in, line)) {
        line = trim(line);
        auto eq = line.find('=');
        if (line.empty() || line[0] == '#' || eq == std::string::npos) {
            continue;
        }
        settings[trim(line.substr(0, eq))] = trim(line.substr(eq + 1));
    }
    return settings;
}

int number(const Settings& settings, const std::string& key) {
    return std::stoi(settings.at(key));
}

std::ifstream open(const std::string& path) {
    std::ifstream in(path);
    if (!in) {
        throw std::runtime_error("cannot open " + path);
    }
    return in;
}

int usage() {
    std::cerr << "usage: inv-cli [-c CONFIG] report STOCK.csv\n"
                 "       inv-cli [-c CONFIG] low STOCK.csv\n"
                 "       inv-cli [-c CONFIG] total STOCK.csv SKU...\n"
                 "       inv-cli [-c CONFIG] lots LOTS.csv YYYY-MM-DD\n";
    return 2;
}

}  // namespace

int main(int argc, char** argv) {
    std::vector<std::string> args(argv + 1, argv + argc);
    std::string config = "config/inventory.conf";
    if (args.size() >= 2 && args[0] == "-c") {
        config = args[1];
        args.erase(args.begin(), args.begin() + 2);
    }
    if (args.size() < 2) {
        return usage();
    }
    const std::string& command = args[0];

    try {
        Settings settings = load_settings(config);
        std::ifstream in = open(args[1]);

        if (command == "report") {
            inv::Inventory stock = inv::load_stock(in);
            inv::write_report(std::cout, stock, inv::parse_columns(settings.at("report_columns")));
        } else if (command == "low") {
            inv::Inventory stock = inv::load_stock(in);
            inv::ReorderPolicy policy;
            policy.reorder_point = number(settings, "reorder_point");
            policy.target = number(settings, "reorder_target");
            policy.pack_size = number(settings, "reorder_pack_size");
            policy.max_order = number(settings, "reorder_max_order");
            for (const inv::Item* item : stock.low_stock(number(settings, "low_stock_threshold"))) {
                int have = stock.available(item->sku);
                std::cout << item->sku << ": " << have << " available, order "
                          << inv::reorder_quantity(have, policy) << '\n';
            }
        } else if (command == "total" && args.size() >= 3) {
            inv::Inventory stock = inv::load_stock(in);
            std::vector<std::string> skus(args.begin() + 2, args.end());
            std::cout << inv::total_available(stock, skus) << '\n';
        } else if (command == "lots" && args.size() == 3) {
            inv::LotTracker lots = inv::load_lots(in);
            std::size_t dropped = lots.expire(inv::Date::parse(args[2]));
            std::cout << "expired lots removed: " << dropped << '\n';
            for (const inv::Lot& lot : lots.lots()) {
                std::cout << lot.lot_id << ' ' << lot.sku << ' ' << lot.quantity << ' '
                          << lot.expires.str() << '\n';
            }
        } else {
            return usage();
        }
    } catch (const std::exception& e) {
        std::cerr << "inv-cli: " << e.what() << '\n';
        return 1;
    }
    return 0;
}
