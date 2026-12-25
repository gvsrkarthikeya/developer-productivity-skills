#include "inventory.hpp"

namespace inv {

int reorder_quantity(int available, const ReorderPolicy& policy) {
    if (policy.pack_size <= 0) {
        throw InventoryError(InventoryError::Code::invalid, "pack_size must be positive");
    }
    if (available > policy.reorder_point) {
        return 0;
    }
    int need = policy.target - available;
    if (need <= 0) {
        return 0;
    }
    int packs = (need + policy.pack_size - 1) / policy.pack_size;
    int units = packs * policy.pack_size;
    if (policy.max_order > 0 && units > policy.max_order) {
        units = policy.max_order - policy.max_order % policy.pack_size;
    }
    return units;
}

}  // namespace inv
