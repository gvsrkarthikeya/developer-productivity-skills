#include "check.h"
#include "inventory.h"

#include <string.h>

static void read_all(FILE *f, char *buf, size_t size)
{
    size_t n;

    rewind(f);
    n = fread(buf, 1, size - 1, f);
    buf[n] = '\0';
}

int main(void)
{
    struct inventory *inv = inv_create();
    char buf[512];
    FILE *out = tmpfile();

    CHECK(out != NULL);
    inv_add(inv, "HW-NUT-M6", "Hex nut M6", 410, 6);
    inv_add(inv, "TL-SAW-HAND", "Hand saw 500 mm", 3, 1899);

    CHECK(inv_report(inv, out, "sku,qty,price_cents") == INV_OK);
    read_all(out, buf, sizeof buf);
    CHECK(strcmp(buf,
                 "sku             qty price_cents\n"
                 "HW-NUT-M6       410        0.06\n"
                 "TL-SAW-HAND       3       18.99\n") == 0);

    CHECK(inv_report(inv, out, "sku,weight") == INV_EINVAL);
    CHECK(inv_report(inv, out, "") == INV_EINVAL);

    fclose(out);
    inv_destroy(inv);
    return CHECK_DONE("test_report");
}
