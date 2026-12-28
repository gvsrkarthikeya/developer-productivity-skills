#include "check.h"
#include "inventory.h"

#include <string.h>

static FILE *csv(const char *text)
{
    FILE *f = tmpfile();

    if (f != NULL) {
        fputs(text, f);
        rewind(f);
    }
    return f;
}

int main(void)
{
    struct inventory *inv = inv_create();
    int bad_line = -1;
    FILE *f;

    f = csv("sku,name,qty,price_cents\n"
            "HW-NUT-M6,Hex nut M6,410,6\n"
            "\n"
            "TL-DRILL-10,Drill bit 10 mm,12,450\r\n");
    CHECK(f != NULL);
    CHECK(inv_import_csv(inv, f, &bad_line) == INV_OK && bad_line == 0);
    fclose(f);
    CHECK(inv_count(inv) == 2);
    CHECK(inv_find(inv, "TL-DRILL-10") != NULL);
    CHECK(strcmp(inv_find(inv, "TL-DRILL-10")->name, "Drill bit 10 mm") == 0);
    CHECK(inv_find(inv, "HW-NUT-M6")->qty == 410);

    f = csv("sku,name,qty,price_cents\n"
            "EL-PLUG,Plug,7,250\n"
            "EL-FUSE,Fuse,many,90\n"
            "EL-LAMP,Lamp,2,1200\n");
    CHECK(inv_import_csv(inv, f, &bad_line) == INV_EINVAL && bad_line == 3);
    fclose(f);
    CHECK(inv_find(inv, "EL-PLUG") != NULL);
    CHECK(inv_find(inv, "EL-LAMP") == NULL);

    f = csv("sku,name,qty,price_cents\n"
            "EL-PLUG,Plug again,1,250\n");
    CHECK(inv_import_csv(inv, f, &bad_line) == INV_EEXIST && bad_line == 2);
    fclose(f);

    f = csv("sku,name,qty,price_cents\n"
            "EL-BULB,Bulb,1,100,extra\n");
    CHECK(inv_import_csv(inv, f, &bad_line) == INV_EINVAL && bad_line == 2);
    fclose(f);

    inv_destroy(inv);
    return CHECK_DONE("test_import");
}
