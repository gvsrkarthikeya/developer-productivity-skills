#include "check.h"
#include "inventory.h"

#include <stdlib.h>
#include <string.h>

int main(void)
{
    struct inventory *inv = inv_create();
    const struct inv_item *it;
    const struct inv_item **low;
    size_t count;

    CHECK(inv != NULL);
    CHECK(inv_add(inv, "HW-BOLT-M6", "Hex bolt M6 x 30", 240, 18) == INV_OK);
    CHECK(inv_add(inv, "TL-SAW-HAND", "Hand saw 500 mm", 3, 1899) == INV_OK);
    CHECK(inv_add(inv, "HW-BOLT-M6", "Duplicate", 1, 1) == INV_EEXIST);
    CHECK(inv_add(inv, "", "No SKU", 1, 1) == INV_ERANGE);
    CHECK(inv_add(inv, "PT-GLUE", "Glue", -1, 399) == INV_EINVAL);
    CHECK(inv_count(inv) == 2);

    it = inv_find(inv, "TL-SAW-HAND");
    CHECK(it != NULL && it->qty == 3 && it->price_cents == 1899);
    CHECK(strcmp(it->name, "Hand saw 500 mm") == 0);
    CHECK(inv_find(inv, "XX") == NULL);
    CHECK(strcmp(inv_first(inv)->sku, "HW-BOLT-M6") == 0);

    CHECK(inv_adjust(inv, "TL-SAW-HAND", -5) == INV_OK);
    CHECK(inv_find(inv, "TL-SAW-HAND")->qty == -2);
    CHECK(inv_adjust(inv, "XX", 1) == INV_ENOTFOUND);

    low = inv_low_stock(inv, 5, &count);
    CHECK(count == 1 && low != NULL && strcmp(low[0]->sku, "TL-SAW-HAND") == 0);
    free(low);
    CHECK(inv_low_stock(inv, -10, &count) == NULL && count == 0);

    CHECK(strcmp(inv_strerror(INV_ENOTFOUND), "SKU not found") == 0);
    CHECK(strcmp(inv_format_price(1899), "18.99") == 0);
    CHECK(strcmp(inv_format_price(5), "0.05") == 0);

    inv_destroy(inv);
    return CHECK_DONE("test_inventory");
}
