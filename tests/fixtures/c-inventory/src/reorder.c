#include "inventory.h"

int inv_reorder_qty(const struct inv_item *item,
                    const struct inv_reorder_policy *policy)
{
    int need, packs, order;

    if (policy->pack_size <= 0)
        return INV_EINVAL;
    if (item->qty > policy->reorder_point)
        return 0;

    need = policy->target - item->qty;
    if (need <= 0)
        return 0;
    packs = (need + policy->pack_size - 1) / policy->pack_size;
    order = packs * policy->pack_size;
    if (order > policy->max_order)
        order = policy->max_order - policy->max_order % policy->pack_size;
    return order;
}
